/// The app's own marks.
///
/// Every icon in index.html is a DRAWN SVG path, not a picture — the comment
/// at :768 says why it matters: the three header marks used to be CDN
/// photographs, "three requests before the header could finish, each one a
/// picture of a shape that takes four lines to draw, and none of them able to
/// take the colour of whatever they sit on."
///
/// Up to now this app substituted a Material glyph that looked roughly right
/// for each one. Roughly right is not right: Material's bell, house and
/// hamburger are different shapes from these, and the difference is the first
/// thing you see holding the two side by side.
///
/// So the paths are pasted in verbatim, each with the file and line it came
/// from. Nothing here is drawn by eye. A mark that changes on the web is a
/// copy-paste to change here.
///
/// All of them are stroked, never filled: `fill="none" stroke="currentColor"`
/// with round caps and joins, on a 24x24 box. [NwsbIcon] rebuilds exactly
/// that wrapper so only the path data has to be carried.
library;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// One drawn mark, on the standard 24x24 box.
class NwsbIcon extends StatelessWidget {
  const NwsbIcon(
    this.body, {
    super.key,
    this.size = 24,
    this.color = Colors.white,
    this.strokeWidth = 1.7,
    this.viewBox = 24,
    this.cap = 'round',
  });

  /// The `<path>`/`<circle>` elements, exactly as they appear in the source.
  final String body;

  final double size;
  final Color color;

  /// `stroke-width`. 1.7 is the app's usual; the header's menu is 1.9 and
  /// the greeting orb's marks are 1.7.
  final double strokeWidth;

  /// The box the path was drawn in. Most are 24; the spill marks and the
  /// black bars' marks are 22, and drawing a 22 path in a 24 box shrinks it
  /// by a tenth and moves it off centre.
  final double viewBox;

  /// `stroke-linecap`. Round everywhere except the tiles' and the deck's
  /// small chevrons, which the markup draws square.
  final String cap;

  @override
  Widget build(BuildContext context) {
    var vb = '0 0 $viewBox $viewBox';
    var inner = body;
    var filled = false;
    const tag = 'FILLED:';
    if (body.startsWith(tag)) {
      final bar = body.indexOf('|');
      vb = body.substring(tag.length, bar);
      inner = body.substring(bar + 1);
      filled = true;
    }
    final svg = filled
        ? '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$vb" fill="currentColor" stroke="none">$inner</svg>'
        : '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$vb" fill="none" '
            'stroke="currentColor" stroke-width="$strokeWidth" '
            'stroke-linecap="$cap" stroke-linejoin="round">$inner</svg>';
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// Liquid-glass orb with one of the app's own SVGs drawn in the middle.
/// Words use [NwsbMarks.word]. Meanings use [NwsbMarks.meaning].
class MarkOrb extends StatelessWidget {
  const MarkOrb({super.key, required this.mark, this.size = 54, this.seed = ''});

  final String mark;
  final double size;
  final String seed;

  static const orbs = [
    'assets/player_entry/orb_calm.png',
    'assets/player_entry/orb_clarity.png',
    'assets/player_entry/orb_evening.png',
    'assets/images/update_orb_coral.png',
    'assets/images/update_orb_lavender.png',
    'assets/images/update_orb_teal.png',
  ];

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(orbs[seed.hashCode.abs() % orbs.length], fit: BoxFit.cover),
            Center(child: NwsbIcon(mark, size: size * 0.46, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

/// The marks themselves. Grouped by where they live, and every one carries
/// the file and line it was copied from.
class NwsbMarks {
  NwsbMarks._();

  // ── The fixed header — index.html:776-796 ────────────────────────────

  static const bell =
      '<path d="M12 3.2a5.8 5.8 0 0 0-5.8 5.8c0 5-2.1 6.6-2.1 6.6h15.8s-2.1-1.6-2.1-6.6A5.8 5.8 0 0 0 12 3.2z"/>'
      '<path d="M10.1 19a2.1 2.1 0 0 0 3.8 0"/>';

  /// The way back to the Normal home. A house, not a "home" glyph.
  static const house = '<path d="M3.4 10.6 12 3.6l8.6 7"/>'
      '<path d="M5.6 9.4V20h12.8V9.4"/>'
      '<path d="M9.8 20v-5.4h4.4V20"/>';

  /// Settings cog — header and menus. Stroke only, 24 box.
  static const gear = '<circle cx="12" cy="12" r="3"/>'
      '<path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.65 1.65 0 0 0 4.68 15a1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.65 1.65 0 0 0 9 4.68a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06A1.65 1.65 0 0 0 19.4 9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/>';

  /// Account mark for the menu.
  static const user = '<circle cx="12" cy="8" r="3.2"/>'
      '<path d="M5.2 19.4a6.8 6.8 0 0 1 13.6 0"/>';

  /// Three rules, and the third is SHORT — which Material's hamburger is
  /// not. Drawn at 1.9 rather than 1.7.
  static const menu = '<path d="M4 7h16M4 12h16M4 17h10"/>';

  // ── The greeting orb — app/js/part083.js:177-186 ─────────────────────
  // "The disc's mark reads the clock: the sun climbing, the sun high, the
  // sun setting, the moon."

  static const sun = '<circle cx="12" cy="12" r="4.4"/>'
      '<path d="M12 2.6v2.4M12 19v2.4M21.4 12H19M5 12H2.6M18.6 5.4 17 7'
      'M7 17l-1.6 1.6M18.6 18.6 17 17M7 7 5.4 5.4"/>';

  static const dawn = '<path d="M3.4 18.4h17.2"/>'
      '<circle cx="12" cy="13.6" r="4"/>'
      '<path d="M12 4.6v2.2M19.2 7.6l-1.6 1.6M4.8 7.6l1.6 1.6"/>';

  static const moon =
      '<path d="M20.4 14.6A8.6 8.6 0 0 1 9.4 3.6a8.6 8.6 0 1 0 11 11z"/>';

  /// timeMark() — :184. Which of the three, by the hour.
  static String forHour(int h) =>
      (h < 5 || h >= 21) ? moon : (h < 9 ? dawn : (h < 17 ? sun : dawn));

  // ── The hero rail — app/js/part083.js:50-66 ──────────────────────────

  static const crown =
      '<path d="M4 8.4l3.6 3.2L12 5.4l4.4 6.2L20 8.4l-1.6 9.2H5.6z"/>'
      '<path d="M5.6 19.6h12.8"/>';

  /// The bag both stores wear. "The same shop, two things sold in it" — the
  /// Word Store's carries a sound wave, the Meaning Store's a line of text.
  static const _bag =
      '<path d="M4.4 7.6h15.2l-1.1 12.2a1.5 1.5 0 0 1-1.5 1.4H7a1.5 1.5 0 0 1-1.5-1.4z"/>'
      '<path d="M8.7 10V6.6a3.3 3.3 0 0 1 6.6 0V10"/>';

  /// The plain bag — `.hs-shop` at :447, and the store sections.
  static const bag = _bag;

  static const word =
      '$_bag<path d="M8.4 15.6v1.6M10.8 13.8v5.2M13.2 12.8v6.2M15.6 15.2v2.4"/>';

  static const meaning = '$_bag<path d="M8.6 14.4h6.8M8.6 17.4h4.4"/>';

  static const book =
      '<path d="M4 5.4h6.4a2 2 0 0 1 2 2v11.2a2.4 2.4 0 0 0-2-1H4z"/>'
      '<path d="M20 5.4h-6.4a2 2 0 0 0-2 2v11.2a2.4 2.4 0 0 1 2-1H20z"/>';

  static const sound = '<path d="M11.4 4.6 6.8 8.6H3.6v6.8h3.2l4.6 4V4.6z"/>'
      '<path d="M15.6 8.8a4.6 4.6 0 0 1 0 6.4M18.4 6a8.6 8.6 0 0 1 0 12"/>';

  static const signature =
      '<path d="M3.6 16.6c3-.4 5-2.2 6.6-5.4 1.2-2.4 2-4.6 3.2-4.6 1 0 1.4 1 1 2.4'
      '-.5 1.8-2 3-3.4 3.6-1.4.6-2 1.4-1.6 2.2.4.8 1.8.9 3.2.4 1.6-.6 2.8-1.6 4-3"/>'
      '<path d="M4 20h16"/>';

  /// The arrow every black bar closes with — `VB_ARROW` and the `.ncb-btn`
  /// mark, drawn at 1.7.
  static const arrow = '<path d="M5 12h14M12 5l7 7-7 7"/>';

  // ── The spills and their bars ────────────────────────────────────────
  // These are drawn on a 22 box, not 24 — pass `viewBox: 22`.

  /// `.spill-circle` on Today's Practice — index.html:1793. A play triangle,
  /// and it is FILLED by its own closing `z` rather than being an outline.
  static const play = '<path d="M5 3.5 18 11 5 18.5z"/>';

  /// The Reader's mark — index.html:1819. Two pages, and the right one is
  /// drawn at 55% so the book reads as open rather than as a rectangle.
  static const reader =
      '<path d="M3 4.5A1.4 1.4 0 0 1 4.4 3H10v16H4.4A1.4 1.4 0 0 1 3 17.6z"/>'
      '<path d="M19 4.5A1.4 1.4 0 0 0 17.6 3H12v16h5.6a1.4 1.4 0 0 0 1.4-1.4z" '
      'stroke-opacity="0.55"/>';

  /// eBooks — index.html:1848. A book behind a book.
  static const ebook =
      '<path d="M4 5.2h9.5a2 2 0 0 1 2 2V18H6a2 2 0 0 1-2-2z"/>'
      '<path d="M8 3h9.2a1.8 1.8 0 0 1 1.8 1.8V15" stroke-opacity="0.55"/>';

  /// `.tp-enter-go` / `.reader-sec-go` — the arrow in the white disc. Drawn
  /// on a 12 box with square caps, which is why it is not [arrow].
  static const enterArrow = '<path d="M2 6H10M7 3L10 6L7 9"/>';

  // ── Section marks ────────────────────────────────────────────────────

  /// The Programmes mark: a compass, a ring and a needle (24 box, stroke).
  static const compass = '<circle cx="12" cy="12" r="8.6"/>'
      '<path d="M15.9 8.1l-2.1 5.7-5.7 2.1 2.1-5.7z"/>'
      '<path d="M12 3.4v1.5M12 19.1v1.5M3.4 12h1.5M19.1 12h1.5"/>';

  /// Limited Time Free — hourglass mark (24 box, stroke). Replaces emoji ⏳.
  static const hourglass =
      '<path d="M6.4 3.6h11.2"/>'
      '<path d="M6.4 20.4h11.2"/>'
      '<path d="M8 3.6v1.4c0 3.1 2.2 5.1 4 6.8 1.8-1.7 4-3.7 4-6.8V3.6"/>'
      '<path d="M8 20.4v-1.4c0-3.1 2.2-5.1 4-6.8 1.8 1.7 4 3.7 4 6.8v1.4"/>'
      '<path d="M10.2 12h3.6"/>';

  /// The streak flame — index.html:997. A 24 box.
  static const flame =
      '<path d="M12 2c1.2 3.6-3.4 4.9-3.4 8.7a3.4 3.4 0 0 0 6.8 0'
      'c0-1.4-.7-2.3-1.2-3 1 .4 3.4 2 3.4 5.6a5.6 5.6 0 0 1-11.2 0'
      'C6.4 9 10.3 7.3 12 2z"/>';

  /// Today's Trending — index.html:1295. A 22 box.
  static const trending = '<path d="M3 17l4-5 4 2 5-7 3 3"/>'
      '<path d="M15 8h4v4"/>';

  /// Where to Begin · My Progress — index.html:1187. Bar chart, 24 box.
  static const bars = '<path d="M4 20h16"/>'
      '<path d="M6.8 20V13M11.4 20V7.2M16 20v-4.6"/>';

  /// Practice stages — white sound circle, not stacked layers.
  static const stages =
      '<circle cx="12" cy="12" r="2.15"/>'
      '<circle cx="12" cy="12" r="5.15"/>'
      '<circle cx="12" cy="12" r="8.35"/>'
      '<path d="M12 1.6v1.7M12 20.7v1.7M1.6 12h1.7M20.7 12h1.7"/>';

  /// Where to Begin · Practice play — index.html:1161. 24 box triangle.
  static const play24 = '<path d="M8 5.2 19 12 8 18.8z"/>';

  /// Where to Begin · Word Science — index.html:1171. Bag + rule.
  static const wordBag = '$_bag<path d="M9 12h6"/>';

  /// Where to Begin · Connect — index.html:1182. Compact two-people.
  static const connectPair =
      '<circle cx="9.4" cy="8.4" r="3.4"/>'
      '<path d="M3.4 19.4a6 6 0 0 1 12 0"/>'
      '<path d="M16.4 5.4a3.4 3.4 0 0 1 0 6M17.6 19.4a6 6 0 0 0-1.6-4.1"/>';

  // Quick Access — index.html:1414-1434. All three on a 22 box.

  static const cart = '<path d="M3 3h1.5l2.5 7h9l2-5H7"/>'
      '<circle cx="9" cy="18.5" r="1.5" fill="currentColor" stroke="none"/>'
      '<circle cx="16" cy="18.5" r="1.5" fill="currentColor" stroke="none"/>';

  static const wishlist =
      '<path d="M11 18S4 13 4 8.5A4.5 4.5 0 0111 5a4.5 4.5 0 017 3.5C18 13 11 18 11 18z"/>';

  static const order =
      '<path d="M4 6.5h14v11a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 4 17.5z"/>'
      '<path d="M7.5 6.5V5a3.5 3.5 0 0 1 7 0v1.5"/>'
      '<path d="M8 11.5h6"/>';

  /// NowssB Connect — index.html:1882. Two figures, and the little curve
  /// between them is the point of it. A 24 box.
  static const people = '<circle cx="6.5" cy="8" r="2.6"/>'
      '<circle cx="17.5" cy="8" r="2.6"/>'
      '<path d="M2.5 19v-1.2a4 4 0 014-4h0a4 4 0 014 4V19'
      'M13.5 19v-1.2a4 4 0 014-4h0a4 4 0 014 4V19"/>'
      '<path d="M9.6 8.4c.9-.9 1.6-.9 2.4 0s1.5.9 2.4 0"/>';

  /// Choose Your Path — app/js/part067.js:45. A 24 box.
  static const gender = '<path d="M12 3.2v17.6"/>'
      '<circle cx="7" cy="8.4" r="2.6"/><circle cx="17" cy="8.4" r="2.6"/>'
      '<path d="M3 17.4v-.8a4 4 0 018 0v.8M13 17.4v-.8a4 4 0 018 0v.8"/>';

  /// `.hhr-cust` — index.html:1772. Two sliders. A 24 box, 1.8.
  static const sliders = '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/>'
      '<circle cx="15" cy="7" r="2.2"/><circle cx="9" cy="17" r="2.2"/>';

  /// `.hhr-feat` — :1777. Four squares.
  static const features =
      '<rect x="3.2" y="3.2" width="7.4" height="7.4" rx="2"/>'
      '<rect x="13.4" y="3.2" width="7.4" height="7.4" rx="2"/>'
      '<rect x="3.2" y="13.4" width="7.4" height="7.4" rx="2"/>'
      '<rect x="13.4" y="13.4" width="7.4" height="7.4" rx="2"/>';

  // ── Connect's five features — app/js/part049.js:200. All on a 24 box.

  static const feed = '<rect x="3" y="3" width="18" height="18" rx="4"/>'
      '<circle cx="8.5" cy="9" r="1.7"/>'
      '<path d="M4 17l4.5-4 3.5 2.8L16 12l4 4.2"/>';

  static const thought = '<path d="M4 6.5A2.5 2.5 0 0 1 6.5 4h11A2.5 2.5 0 0 1 20 6.5v7a2.5 2.5 0 0 1-2.5 2.5H10l-4 3.5V16h0A2.5 2.5 0 0 1 4 13.5z"/>'
      '<path d="M8 8.6h8M8 11.6h5"/>';

  static const quote = '<path d="M5 17c0-4 1.2-7 4.4-9"/><path d="M5 12.4h3.6V17H5z"/>'
      '<path d="M13.4 17c0-4 1.2-7 4.4-9"/><path d="M13.4 12.4H17V17h-3.6z"/>';

  static const shield = '<path d="M12 3l7 2.6v5.6c0 4.4-3 8-7 9.8-4-1.8-7-5.4-7-9.8V5.6z"/>'
      '<path d="M9 12l2.2 2.2L15.4 10"/>';

  static const stories =
      '<circle cx="12" cy="12" r="9" stroke-dasharray="2.6 2.4"/>'
      '<circle cx="12" cy="12" r="4.4"/>';

  static const reels = '<rect x="3" y="4.5" width="18" height="15" rx="3"/>'
      '<path d="M3 9h18M8 4.5l2 4.5M14 4.5l2 4.5"/>'
      '<path d="M11 12.2l4 2.1-4 2.1z" fill="currentColor"/>';

  static const discover = '<circle cx="12" cy="12" r="9"/>'
      '<path d="M15.6 8.4l-2.1 5.1-5.1 2.1 2.1-5.1z"/>';

  static const verified =
      '<path d="M12 2.6l2.3 1.7 2.9.2 1 2.7 2.2 1.9-1 2.7 1 2.7-2.2 1.9-1 2.7'
      '-2.9.2L12 21.4l-2.3-1.7-2.9-.2-1-2.7-2.2-1.9 1-2.7-1-2.7 2.2-1.9 1-2.7z"/>'
      '<path d="M8.6 12l2.2 2.2 4.6-4.7"/>';

  /// `.hhr-earn` — :1782. A coin with a stroke through it.
  static const earn = '<circle cx="12" cy="12" r="8.4"/>'
      '<path d="M14.6 9.3c-.5-.9-1.5-1.4-2.6-1.4-1.6 0-2.7.8-2.7 2 0 2.7 5.4 1.3 5.4 4.1'
      ' 0 1.2-1.1 2.1-2.7 2.1-1.2 0-2.2-.5-2.7-1.5"/>'
      '<path d="M12 5.6v1.9M12 16.5v1.9"/>';

  /// Refresh arrows. Update only — never the coin.
  static const update = '<path d="M20 12a8 8 0 0 1-13.6 5.7"/><path d="M4 20v-5.2h5.2"/>'
      '<path d="M4 12a8 8 0 0 1 13.6-5.7"/><path d="M20 4v5.2h-5.2"/>';

  /// Ticket. Coupons only.
  static const coupon = '<path d="M4 8.2h16v2.2a2 2 0 0 0 0 3.2v2.2H4v-2.2a2 2 0 0 0 0-3.2z"/>'
      '<path d="M12 8.2v7.6"/>';

  /// Star. Rewards only.
  static const rewards = '<path d="M12 3.2l2.2 4.5 4.9.7-3.5 3.4.8 4.9L12 14.3 7.6 16.7l.8-4.9-3.5-3.4 4.9-.7z"/>';

  /// Two people. Reference only.
  static const reference = '<circle cx="8" cy="8" r="2.4"/><circle cx="16" cy="9" r="2"/>'
      '<path d="M3.6 18.2c.6-2.6 2.4-4 4.4-4s3.8 1.4 4.4 4"/><path d="M13 14.4c1.6-.3 3.2.4 4 2.2"/>';

  /// Same piggy as the home Earn button (`Icons.savings_outlined`).
  static const piggy = 'FILLED:0 -960 960 960|'
      '<path d="M640-520q17 0 28.5-11.5T680-560q0-17-11.5-28.5T640-600q-17 0-28.5 11.5T600-560q0 17 11.5 28.5T640-520Zm-320-80h200v-80H320v80ZM180-120q-34-114-67-227.5T80-580q0-92 64-156t156-64h200q29-38 70.5-59t89.5-21q25 0 42.5 17.5T720-820q0 6-1.5 12t-3.5 11q-4 11-7.5 22.5T702-751l91 91h87v279l-113 37-67 224H480v-80h-80v80H180Zm60-80h80v-80h240v80h80l62-206 98-33v-141h-40L620-720q0-20 2.5-38.5T630-796q-29 8-51 27.5T547-720H300q-58 0-99 41t-41 99q0 98 27 191.5T240-200Zm240-298Z"/>';

  /// Gift with a bow. Not the shop bag, not a plain rectangle.
  static const gift = 'FILLED:0 0 24 24|'
      '<path d="M20 6h-2.18c.11-.31.18-.65.18-1 0-1.66-1.34-3-3-3-1.05 0-1.96.54-2.5 1.35l-.5.67-.5-.68C10.96 2.54 10.05 2 9 2 7.34 2 6 3.34 6 5c0 .35.07.69.18 1H4c-1.11 0-1.99.89-1.99 2L2 19c0 1.11.89 2 2 2h16c1.11 0 2-.89 2-2V8c0-1.11-.89-2-2-2zm-5-2c.55 0 1 .45 1 1s-.45 1-1 1-1-.45-1-1 .45-1 1-1zM9 4c.55 0 1 .45 1 1s-.45 1-1 1-1-.45-1-1 .45-1 1-1zm11 15H4v-2h16v2zm0-5H4V8h5.08L7 10.83 8.62 12 11 8.76l1-1.36 1 1.36L15.38 12 17 10.83 14.92 8H20v6z"/>';
}
