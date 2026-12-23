/// Settings → Themes: the one place to choose among the four looks
/// (Ribon, Dec 23: "in the settings page add a page called themes … do not
/// put it in the home a button to switch"). Each look has its own preview.
library;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import 'ultra/ultra_art.dart';

TextStyle _dm(double size, FontWeight w, {Color color = const Color(0xFF17171C), double? height, double? spacing}) =>
    // Family comes from the app theme (DM Sans), so offstage tabs never fetch fonts.
    TextStyle(fontSize: size, fontWeight: w, color: color, height: height, letterSpacing: spacing);

class ThemeInfo {
  const ThemeInfo(this.look, this.key, this.name, this.blurb);
  final int look;
  final String key;
  final String name;
  final String blurb;
}

const kThemes = <ThemeInfo>[
  ThemeInfo(0, 'simple', 'Simple', 'Soft light pages, white cards and a warm coral accent.'),
  ThemeInfo(1, 'ultra', 'Ultra Simple', 'Crisp white, bold type and clean surfaces. No films.'),
  ThemeInfo(2, 'classic', 'NowssB Classic', 'Glass cards over moving films — the original NowssB.'),
  ThemeInfo(3, 'trending', 'NowssB Trending', "Today's Trending cards on a still dark picture."),
  ThemeInfo(4, 'sotto', 'NowssB Sotto', 'Pitch-black iOS 26 Liquid Glass dashboard, waveform timeline & live voice orb.'),
];

/// A small phone showing [look]. Every look has its own picture.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key, required this.look});
  final int look;

  @override
  Widget build(BuildContext context) {
    final Widget screen = switch (look) {
      0 => const _Drawn(_SimpleScreen()),
      1 => const _Drawn(_UltraScreen()),
      2 => const _Drawn(_ClassicScreen()),
      3 => const _Drawn(_TrendingScreen()),
      _ => const _Drawn(_SottoScreen()),
    };
    return AspectRatio(
      key: ValueKey('theme-preview-$look'),
      aspectRatio: 390 / 844 + 0.012,
      child: Container(
        padding: const EdgeInsets.all(3.5),
        decoration: BoxDecoration(
          color: const Color(0xFF0B0C0F),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFF2A2C31)),
          boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(22), child: screen),
      ),
    );
  }
}

/// Simple: soft light page, white cards, a warm coral accent, the Store
/// image (no photos of people, no word posters).
class _SimpleScreen extends StatelessWidget {
  const _SimpleScreen();

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF16161A);
    const soft = Color(0xFFE4E4EA);
    const coral = Color(0xFFFF7A59);
    Widget card(Widget child, {double h = 40}) => Container(
          height: h,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: soft),
          ),
          child: child,
        );
    return ColoredBox(
      color: const Color(0xFFF6F6F8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _bar(14, 14, ink, 7),
              const SizedBox(width: 5),
              _bar(40, 6, ink),
              const Spacer(),
              _bar(12, 12, soft, 6),
              const SizedBox(width: 4),
              _bar(12, 12, soft, 6),
            ]),
            const SizedBox(height: 10),
            card(Row(children: [
              _bar(18, 18, coral, 9),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [_bar(44, 5, ink), const SizedBox(height: 4), _bar(30, 4, soft)],
              ),
            ])),
            const SizedBox(height: 7),
            _bar(160, 14, Colors.white, 7),
            const SizedBox(height: 8),
            Expanded(
              flex: 6,
              child: Container(
                decoration: BoxDecoration(
                  color: ink,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(60, 7, Colors.white),
                    const SizedBox(height: 6),
                    Expanded(child: Center(child: _photo(kUltraStoreImage, 8))),
                    const SizedBox(height: 6),
                    Row(children: [
                      _bar(30, 10, const Color(0xFF34343A), 5),
                      const Spacer(),
                      _bar(40, 10, coral, 5),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 3,
              child: Row(children: [
                Expanded(child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_bar(30, 5, ink), const SizedBox(height: 4), _bar(22, 4, soft)]), h: double.infinity)),
                const SizedBox(width: 6),
                Expanded(child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_bar(30, 5, ink), const SizedBox(height: 4), _bar(22, 4, soft)]), h: double.infinity)),
              ]),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [for (var i = 0; i < 5; i++) _bar(8, 8, i == 0 ? ink : const Color(0xFFD0D0D6), 4)],
            ),
          ],
        ),
      ),
    );
  }
}

/// NowssB Classic: frosted glass cards on a dark page.
class _ClassicScreen extends StatelessWidget {
  const _ClassicScreen();

  @override
  Widget build(BuildContext context) {
    const glass = Color(0x22FFFFFF);
    const line = Color(0x33FFFFFF);
    Widget pane(Widget child) => Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: glass,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: line),
          ),
          child: child,
        );
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1A1F), Color(0xFF050506)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _bar(14, 14, Colors.white, 7),
              const SizedBox(width: 5),
              _bar(36, 6, Colors.white),
              const Spacer(),
              _bar(12, 12, glass, 6),
              const SizedBox(width: 4),
              _bar(12, 12, glass, 6),
            ]),
            const SizedBox(height: 10),
            pane(Row(children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_bar(50, 6, Colors.white), const SizedBox(height: 4), _bar(34, 4, line)],
              ),
              const Spacer(),
              _bar(16, 16, Colors.white, 8),
            ])),
            const SizedBox(height: 7),
            Row(children: [
              Expanded(child: pane(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_bar(20, 4, Colors.white), const SizedBox(height: 4), _bar(30, 4, line)]))),
              const SizedBox(width: 6),
              Expanded(child: pane(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_bar(20, 4, Colors.white), const SizedBox(height: 4), _bar(30, 4, line)]))),
            ]),
            const SizedBox(height: 7),
            Expanded(
              child: pane(Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(46, 6, Colors.white),
                  const SizedBox(height: 6),
                  Expanded(child: Center(child: _photo(kUltraStoreImage, 8))),
                  const SizedBox(height: 6),
                  Row(children: [
                    _bar(36, 10, Colors.white, 5),
                    const Spacer(),
                    _bar(10, 10, Colors.white, 5),
                  ]),
                ],
              )),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [for (var i = 0; i < 5; i++) _bar(8, 8, i == 0 ? Colors.white : line, 4)],
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays a drawn preview out at phone-thumbnail size, then scales it to fit.
class _Drawn extends StatelessWidget {
  const _Drawn(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        child: SizedBox(width: 180, height: 180 * 844 / 390, child: child),
      );
}

Widget _bar(double w, double h, Color c, [double r = 4]) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(r)),
    );

Widget _photo(String asset, double r) => ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: Image.asset(asset, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
    );

/// Ultra Simple: white page, title, search pill, chips, photo cards.
class _UltraScreen extends StatelessWidget {
  const _UltraScreen();

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF17171C);
    const field = Color(0xFFF0F0F3);
    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [_bar(60, 8, ink), const Spacer(), _bar(9, 9, ink, 5)]),
            const SizedBox(height: 9),
            Container(height: 15, decoration: BoxDecoration(color: field, borderRadius: BorderRadius.circular(8))),
            const SizedBox(height: 7),
            Row(children: [
              _bar(30, 11, ink, 6),
              const SizedBox(width: 4),
              _bar(26, 11, field, 6),
              const SizedBox(width: 4),
              _bar(26, 11, field, 6),
            ]),
            const SizedBox(height: 8),
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE6E6EA)),
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _bar(34, 6, ink),
                        _bar(24, 4, const Color(0xFFB9B9C0)),
                        _bar(46, 10, ink, 5),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  SizedBox(width: 30, child: _photo(kUltraStoreImage, 7)),
                ]),
              ),
            ),
            const SizedBox(height: 7),
            Expanded(
              flex: 7,
              child: Row(children: [
                Expanded(flex: 3, child: _photo(kUltraStoreImage, 10)),
                const SizedBox(width: 6),
                Expanded(flex: 2, child: _photo(kUltraStoreImage, 10)),
              ]),
            ),
            const SizedBox(height: 7),
            Expanded(flex: 4, child: _photo(kUltraStoreImage, 10)),
            const SizedBox(height: 7),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [for (var i = 0; i < 5; i++) _bar(8, 8, i == 0 ? ink : const Color(0xFFD0D0D6), 4)],
            ),
          ],
        ),
      ),
    );
  }
}

/// NowssB Trending: still dark picture, editorial title, matte cards and a
/// white action strip.
class _TrendingScreen extends StatelessWidget {
  const _TrendingScreen();

  @override
  Widget build(BuildContext context) {
    const matte = Color(0xCC0B0B0E);
    const line = Color(0x33FFFFFF);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF0B0B0E)),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 18, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bar(26, 4, const Color(0x99FFFFFF)),
              const SizedBox(height: 6),
              Text('Today', style: _dm(17, FontWeight.w800, color: Colors.white, height: 1)),
              Text('Trending', style: _dm(17, FontWeight.w300, color: Colors.white, height: 1)),
              const Spacer(flex: 3),
              Container(
                height: 58,
                decoration: BoxDecoration(
                  color: matte,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(children: [
                  Expanded(
                    child: Container(
                      color: Colors.black,
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(width: 9, height: 9, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                          _bar(30, 5, Colors.white),
                          _bar(22, 5, Colors.white),
                        ],
                      ),
                    ),
                  ),
                  Container(width: 1, color: Colors.white),
                  Expanded(
                    child: Image.asset(kUltraStoreImage, fit: BoxFit.cover),
                  ),
                ]),
              ),
              Container(
                height: 13,
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(children: [_bar(26, 4, Colors.black), const Spacer(), const Icon(Icons.arrow_forward_rounded, size: 9)]),
              ),
              const SizedBox(height: 7),
              Row(children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 22,
                      decoration: BoxDecoration(color: matte, borderRadius: BorderRadius.circular(7), border: Border.all(color: line)),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 7),
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: matte, borderRadius: BorderRadius.circular(10), border: Border.all(color: line)),
                  child: Column(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: Row(children: [
                            _bar(7, 4, const Color(0x99FFFFFF)),
                            const SizedBox(width: 5),
                            _bar(34, 5, Colors.white),
                          ]),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 14,
                decoration: BoxDecoration(color: const Color(0xE60B0B0E), borderRadius: BorderRadius.circular(7)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ThemesPage extends StatelessWidget {
  const ThemesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('themes-page'),
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Settings.instance,
          builder: (context, _) {
            final current = Settings.instance.homeLook;
            return ListView(
              padding: EdgeInsets.fromLTRB(0, 0, 0, 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF17171C)),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(child: Text('Themes', style: _dm(22, FontWeight.w800, spacing: -0.3))),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                  child: Text('Pick how every page of NowssB looks. You can change it any time.',
                      style: _dm(13.5, FontWeight.w500, color: const Color(0xFF7A7D86), height: 1.4)),
                ),
                for (final t in kThemes)
                  _ThemeCard(
                    info: t,
                    active: current == t.look,
                    onPick: () async {
                      AppHaptics.selection();
                      await Settings.instance.setHomeLook(t.look);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text('Theme set to ${t.name}')));
                      }
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.info, required this.active, required this.onPick});
  final ThemeInfo info;
  final bool active;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF17171C);
    return Semantics(
      button: true,
      selected: active,
      label: info.name,
      child: GestureDetector(
        key: ValueKey('theme-${info.key}'),
        behavior: HitTestBehavior.opaque,
        onTap: onPick,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: active ? ink : const Color(0xFFE8E8EC), width: active ? 2 : 1),
          ),
          child: Row(
            children: [
              SizedBox(width: 92, child: ThemePreview(look: info.look)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(info.name, style: _dm(17, FontWeight.w800, spacing: -0.2)),
                    const SizedBox(height: 4),
                    Text(info.blurb, style: _dm(12.5, FontWeight.w500, color: const Color(0xFF7A7D86), height: 1.35)),
                    const SizedBox(height: 12),
                    Container(
                      key: ValueKey('theme-${info.key}-${active ? 'active' : 'use'}'),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? ink : const Color(0xFFF2F2F4),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (active) ...[
                            const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                            const SizedBox(width: 5),
                          ],
                          Text(active ? 'In use' : 'Use this theme',
                              style: _dm(12.5, FontWeight.w700, color: active ? Colors.white : ink)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _SottoScreen extends StatelessWidget {
  const _SottoScreen();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                const Spacer(),
                Container(width: 16, height: 16, decoration: BoxDecoration(color: const Color(0x33FFFFFF), shape: BoxShape.circle, border: Border.all(color: const Color(0x55FFFFFF), width: 0.7))),
              ],
            ),
            const SizedBox(height: 10),
            Container(width: 44, height: 4, color: const Color(0x55FFFFFF)),
            const SizedBox(height: 4),
            Container(width: 74, height: 7, color: Colors.white),
            const SizedBox(height: 4),
            Container(width: 56, height: 7, color: Colors.white),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final h in [8.0, 18.0, 10.0, 22.0, 12.0, 26.0, 14.0, 20.0, 9.0, 16.0])
                  Container(width: 2, height: h, decoration: BoxDecoration(color: const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(2))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: AspectRatio(aspectRatio: 1, child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), gradient: const RadialGradient(colors: [Color(0xFFE52267), Color(0xFFCFA0AF)]))))),
                const SizedBox(width: 6),
                Expanded(child: AspectRatio(aspectRatio: 1, child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1A2298), Color(0xFFD99488)]))))),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(child: Container(height: 18, decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(99), border: Border.all(color: const Color(0x55FFFFFF), width: 0.7)))),
                const SizedBox(width: 6),
                Container(width: 18, height: 18, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
