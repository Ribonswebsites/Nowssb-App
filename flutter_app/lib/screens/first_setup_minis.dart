/// Miniature NowssB screen layouts drawn inside the first-install setup
/// phone frames (Ribon, Dec 28: "put the layout"). Clean Flutter widgets,
/// the real NowssB wordmark and the real NowssB orbs — never the Store bag
/// image, never word posters.
library;

import '../theme/grove.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/nowssb_logo.dart';
import '../widgets/unique_orb.dart';

const _dw = 180.0;
const _dh = _dw * 844 / 390;

/// Scales a 180-wide phone-screen design to whatever the frame gives it, and
/// keeps the onboarding text scale from reflowing the miniature.
class _Mini extends StatelessWidget {
  const _Mini({required this.child, required this.background});
  final Widget child;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: _dw,
          height: _dh,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.noScaling,
            ),
            child: IgnorePointer(child: child),
          ),
        ),
      ),
    );
  }
}

TextStyle _t(double size, FontWeight w, Color c, {double? spacing, double? height}) =>
    GoogleFonts.dmSans(
        fontSize: size,
        fontWeight: w,
        color: c,
        letterSpacing: spacing,
        height: height ?? 1.1);

Widget _orb(OrbVariant v, double size, {Widget? child, Color rim = const Color(0xC8FFFFFF)}) =>
    Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: rim, width: 0.8),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1.5)),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            UniqueOrb(variant: v, moving: false),
            if (child != null) Center(child: child),
          ],
        ),
      ),
    );

Widget _dot(double size, Color c, {Widget? child}) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      child: child == null ? null : Center(child: child),
    );

// ───────────────────────── Player (Listen, then speak) ─────────────────────

/// Miniature NowssB Player: obsidian canvas, prism ear hero, the word, the
/// Listening · Practising pill, the copper play orb with its tick dial, and
/// the staggered 2×2 coloured orb buttons.
class MiniPlayerScreen extends StatelessWidget {
  const MiniPlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    return _Mini(
      background: Colors.black,
      child: Stack(
        children: [
          // Prism hero glow behind the ear.
          Positioned(
            left: 0,
            right: 0,
            top: 30,
            height: 150,
            child: Image.asset('assets/player/player_hero_ear_prism.jpg',
                fit: BoxFit.cover, alignment: Alignment.center),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 150,
            height: 32,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withValues(alpha: 0), Colors.black],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _dot(16, white,
                        child: const Icon(Icons.arrow_back_rounded,
                            size: 9, color: Colors.black)),
                    const Spacer(),
                    Row(children: [
                      Container(
                          width: 10,
                          height: 2.5,
                          decoration: BoxDecoration(
                              color: white,
                              borderRadius: BorderRadius.circular(2))),
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: const EdgeInsets.only(left: 2.5),
                          child: _dot(2.5, const Color(0x66FFFFFF)),
                        ),
                    ]),
                    const Spacer(),
                    Text('Skip', style: _t(7, FontWeight.w600, white)),
                  ],
                ),
                const SizedBox(height: 128),
                Text('Pitta',
                    style: _t(17, FontWeight.w500, white, spacing: -0.3)),
                Text('Normal Voice',
                    style: _t(17, FontWeight.w500, white, spacing: -0.3)),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(colors: [
                      Color(0xFF7A2A3A),
                      Color(0xFF2A2230),
                      Color(0xFF1B1B20),
                    ]),
                    border: Border.all(color: const Color(0x22FFFFFF), width: 0.6),
                  ),
                  child: Text('Fire, transformation — a Sanskrit word',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: _t(6.5, FontWeight.w500, const Color(0xEEFFFFFF))),
                ),
                const SizedBox(height: 7),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C20),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: const Color(0x33FFFFFF), width: 0.6),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(colors: [
                            Color(0xFF5A5A62),
                            Color(0xFF3A3A40),
                          ]),
                        ),
                        child: Row(children: [
                          const Icon(Icons.graphic_eq_rounded,
                              size: 7, color: white),
                          const SizedBox(width: 2),
                          Text('Listening', style: _t(6.5, FontWeight.w700, white)),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        child: Row(children: [
                          const Icon(Icons.record_voice_over_outlined,
                              size: 7, color: Color(0xAAFFFFFF)),
                          const SizedBox(width: 2),
                          Text('Practising',
                              style: _t(6.5, FontWeight.w600,
                                  const Color(0xAAFFFFFF))),
                        ]),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 6),
                // Copper play orb inside the tick dial.
                Center(
                  child: SizedBox(
                    width: 50,
                    height: 50,
                    child: Stack(alignment: Alignment.center, children: [
                      const CustomPaint(
                          size: Size(50, 50), painter: _TickDial()),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: const Color(0xC8FFFFFF), width: 0.8),
                          boxShadow: const [
                            BoxShadow(color: Color(0x66FF9B52), blurRadius: 10),
                          ],
                        ),
                        child: ClipOval(
                          child: Stack(fit: StackFit.expand, children: [
                            Image.asset('assets/images/player_home_orb.png',
                                fit: BoxFit.cover),
                            const Center(
                              child: Icon(Icons.graphic_eq_rounded,
                                  size: 12, color: white),
                            ),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(child: _OrbCluster()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TickDial extends CustomPainter {
  const _TickDial();
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 1;
    final p = Paint()
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;
    const n = 60;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * 3.14159265 / n;
      final long = i % 5 == 0;
      final inner = r - (long ? 4.0 : 2.5);
      p.color = i == 15 ? const Color(0xFFFFC83D) : const Color(0x99FFFFFF);
      final dir = Offset.fromDirection(a - 3.14159265 / 2);
      canvas.drawLine(c + dir * inner, c + dir * r, p);
    }
    canvas.drawCircle(
        c,
        r - 7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x55FFFFFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Staggered 2×2 coloured orb buttons with the centre hairline, arrow and bar.
class _OrbCluster extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget b(OrbVariant v, double s, IconData icon) =>
        _orb(v, s, child: Icon(icon, size: s * 0.44, color: Colors.white));
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      final big = (h * 0.46).clamp(18.0, 34.0);
      final small = big * 0.8;
      return Center(
        child: SizedBox(
          width: 124,
          height: h,
          child: Stack(children: [
            Align(
              alignment: Alignment.center,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                    width: 0.6,
                    height: h * 0.22,
                    color: const Color(0x45FFFFFF)),
                const Icon(Icons.arrow_upward_rounded,
                    size: 6, color: Colors.white),
                const SizedBox(height: 3),
                Container(
                    width: 1.2,
                    height: h * 0.18,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2))),
              ]),
            ),
            Positioned(
                left: 6,
                top: 0,
                child: b(OrbVariant.lavenderBlue, big, Icons.headphones_outlined)),
            Positioned(
                right: 6,
                top: 0,
                child: b(OrbVariant.tealGold, big, Icons.grid_view_rounded)),
            Positioned(
                left: 22,
                bottom: 0,
                child: b(OrbVariant.peachCopper, small, Icons.tune_rounded)),
            Positioned(
                right: 22,
                bottom: 0,
                child: b(OrbVariant.obsidianGoldRing, small,
                    Icons.menu_book_rounded)),
          ]),
        ),
      );
    });
  }
}

// ───────────────────────── My routine (Your daily routine) ─────────────────

/// Miniature NowssB My routine: frosted header with the 7:00 AM chip, and the
/// Morning / Afternoon / Evening / Night ritual cards with coloured orbs.
class MiniRoutineScreen extends StatelessWidget {
  const MiniRoutineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF161C27);
    Widget card(String when, String time, String words, OrbVariant v,
        List<Color> tint) {
      return Expanded(
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: tint),
            border: Border.all(color: Colors.white, width: 0.8),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: Row(children: [
            _orb(v, 26),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(when, style: _t(9.5, FontWeight.w700, ink)),
                  const SizedBox(height: 1.5),
                  Text('$words · $time',
                      maxLines: 1,
                      style: _t(6.5, FontWeight.w500, const Color(0xFF5C6070))),
                ],
              ),
            ),
            _dot(14, ink,
                child: const Icon(Icons.play_arrow_rounded,
                    size: 9, color: Colors.white)),
          ]),
        ),
      );
    }

    return _Mini(
      background: const Color(0xFFF3F1F6),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEDE7F3), Color(0xFFF6F5F8), Color(0xFFEFF3F1)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 14, 9, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                _dot(18, Colors.white,
                    child: const Icon(Icons.chevron_left_rounded,
                        size: 12, color: ink)),
                Expanded(
                  child: Column(children: [
                    Text('My routine', style: _t(10, FontWeight.w700, ink)),
                    Text('4 rituals today',
                        style:
                            _t(6, FontWeight.w500, const Color(0xFF7A7D88))),
                  ]),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(children: [
                    const Icon(Icons.schedule_rounded, size: 7, color: ink),
                    const SizedBox(width: 2),
                    Text('7:00 AM', style: _t(6.5, FontWeight.w700, ink)),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                decoration: BoxDecoration(
                  color: const Color(0xCCFFFFFF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white, width: 0.8),
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Today',
                            style: _t(6, FontWeight.w600,
                                const Color(0xFF7A7D88),
                                spacing: 0.6)),
                        Text('12 words', style: _t(13, FontWeight.w700, ink)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 30,
                    height: 30,
                    child: Stack(alignment: Alignment.center, children: [
                      CircularProgressIndicator(
                        value: 0.35,
                        strokeWidth: 2.5,
                        backgroundColor: const Color(0xFFE3E1E8),
                        valueColor: const AlwaysStoppedAnimation(
                            Color(0xFF2E9E6B)),
                      ),
                      Text('4/12', style: _t(6, FontWeight.w700, ink)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              card('Morning', '7:00 AM', '4 words', OrbVariant.peachCopper,
                  const [Color(0xFFFFFFFF), Color(0xFFFFEFE6)]),
              card('Afternoon', '1:00 PM', '3 words', OrbVariant.tealGold,
                  const [Color(0xFFFFFFFF), Color(0xFFE6F5F1)]),
              card('Evening', '6:30 PM', '3 words', OrbVariant.lavenderBlue,
                  const [Color(0xFFFFFFFF), Color(0xFFEDE9FB)]),
              card('Night', '9:30 PM', '2 words', OrbVariant.obsidianGoldRing,
                  const [Color(0xFFFFFFFF), Color(0xFFF6EFD9)]),
              const SizedBox(height: 2),
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.add_rounded, size: 8, color: Colors.white),
                    const SizedBox(width: 3),
                    Text('Create your routine',
                        style: _t(7, FontWeight.w600, Colors.white)),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Home looks (Choose your look) ───────────────────

/// Miniature NowssB Home for the look picker. [sculpt] draws the sage Sculpt
/// look; otherwise the Classic light home.
class MiniHomeScreen extends StatelessWidget {
  const MiniHomeScreen({super.key, required this.sculpt});
  final bool sculpt;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF16161A);
    const muted = Color(0xFF8A8A94);
    final sage = sculpt;
    Widget orbLabel(OrbVariant v, String label, {Color color = ink}) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sage)
              GroveOrbReplacement(size: 30, slot: v.index)
            else
              _orb(v, 30),
            const SizedBox(height: 3),
            Text(label, style: _t(6.5, FontWeight.w600, color)),
          ],
        );
    return _Mini(
      background: const Color(0xFFF7F7F8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const NowssBLogo(height: 13, animate: false),
                  const Spacer(),
                  const Icon(Icons.notifications_none_rounded,
                      size: 11, color: ink),
                  const SizedBox(width: 6),
                  const Icon(Icons.settings_outlined, size: 11, color: ink),
                ]),
                const SizedBox(height: 8),
                Container(
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE6E6EA), width: 0.6),
                  ),
                  child: Row(children: [
                    const Icon(Icons.search_rounded, size: 9, color: muted),
                    const SizedBox(width: 4),
                    Text('Search words, meanings, …',
                        style: _t(6.5, FontWeight.w500, muted)),
                  ]),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: ink, borderRadius: BorderRadius.circular(20)),
                    child: Text('Trending',
                        style: _t(6.5, FontWeight.w700, Colors.white)),
                  ),
                  const SizedBox(width: 9),
                  Text('Words', style: _t(6.5, FontWeight.w600, muted)),
                  const SizedBox(width: 9),
                  Text('Meanings', style: _t(6.5, FontWeight.w600, muted)),
                ]),
                const SizedBox(height: 7),
                if (!sage) ...[
                  Text('Hello, Practitio…',
                      maxLines: 1,
                      style: _t(17, FontWeight.w400, ink, spacing: -0.4)),
                  const SizedBox(height: 7),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      orbLabel(OrbVariant.peachCopper, 'Store'),
                      orbLabel(OrbVariant.lavenderBlue, 'Request'),
                      orbLabel(OrbVariant.tealGold, 'Earn'),
                    ],
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF6E9A78), Color(0xFF4F7D5C)],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello, Pra…',
                            style: _t(15, FontWeight.w400,
                                const Color(0xFFF1E7B8))),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            orbLabel(OrbVariant.emeraldGold, 'Store',
                                color: Colors.white),
                            orbLabel(OrbVariant.sageMint, 'Request',
                                color: Colors.white),
                            orbLabel(OrbVariant.bronzeJade, 'Earn',
                                color: Colors.white),
                          ],
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 7, 7, 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: sage ? null : Colors.white,
                    gradient: sage
                        ? const LinearGradient(
                            colors: [Color(0xFF6E9A78), Color(0xFF4F7D5C)])
                        : null,
                    border: sage
                        ? null
                        : Border.all(color: const Color(0xFFE6E6EA), width: 0.6),
                  ),
                  child: Row(children: [
                    if (sage)
                      const GroveOrbReplacement(size: 26, slot: 2)
                    else
                      _orb(OrbVariant.midnightAmber, 26),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Morning',
                              style: _t(6, FontWeight.w500,
                                  sage ? const Color(0xCCFFFFFF) : muted)),
                          Text('Start your\nmeditation',
                              style: _t(9.5, FontWeight.w700,
                                  sage ? Colors.white : ink,
                                  height: 1.05)),
                        ],
                      ),
                    ),
                    sage
                        ? Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6)),
                            child: const Icon(Icons.play_arrow_rounded,
                                size: 11, color: ink),
                          )
                        : _dot(18, ink,
                            child: const Icon(Icons.play_arrow_rounded,
                                size: 11, color: Colors.white)),
                  ]),
                ),
                const SizedBox(height: 9),
                Row(children: [
                  Text('Your streak', style: _t(9.5, FontWeight.w700, ink)),
                  const Spacer(),
                  Text('See all', style: _t(6.5, FontWeight.w500, muted)),
                ]),
                const SizedBox(height: 5),
                Container(
                  height: 62,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: sage
                          ? const [Color(0xFF6E9A78), Color(0xFF3F6B4E)]
                          : const [Color(0xFFFBE3EA), Color(0xFFF3C9D6)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today, 28 December',
                          style: _t(6, FontWeight.w500,
                              sage ? const Color(0xDDFFFFFF) : const Color(0xFF7A5560))),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Day 0',
                              style: _t(20, FontWeight.w300,
                                  sage ? const Color(0xFFF1E7B8) : ink)),
                          const SizedBox(width: 5),
                          Container(
                            margin: const EdgeInsets.only(bottom: 3),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10)),
                            child: Text('Begin today',
                                style: _t(5.5, FontWeight.w700, ink)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Bottom nav with the five NowssB orb tabs.
          Container(
            margin: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(color: Color(0x14000000), blurRadius: 6),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final (v, label, icon) in const [
                  (OrbVariant.roseMagenta, 'Home', Icons.home_outlined),
                  (OrbVariant.sapphireCyan, 'Practice', Icons.graphic_eq_rounded),
                  (OrbVariant.tealGold, 'Library', Icons.grid_view_rounded),
                  (OrbVariant.obsidianGoldRing, 'Store', Icons.shopping_bag_outlined),
                  (OrbVariant.emeraldGold, 'Profile', Icons.person_outline_rounded),
                ])
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    if (sage)
                      GroveGlassDisc(
                          size: 16,
                          child: Icon(icon, size: 8, color: Colors.white))
                    else
                      _orb(v, 16,
                          child: Icon(icon, size: 8, color: Colors.white)),
                    const SizedBox(height: 1.5),
                    Text(label, style: _t(4.8, FontWeight.w600, ink)),
                  ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
