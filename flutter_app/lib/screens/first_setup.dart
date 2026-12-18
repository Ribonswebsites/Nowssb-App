/// First-install setup (Ribon, Dec 18): a clean white, three-page flow in
/// the layout of the reference setup screens — a soft grey "× Skip" pill top
/// left, the picture in the middle, a large bold heading with a short line
/// under it, and at the bottom the progress dots with round back / next
/// buttons. No glass, no background video.
///
///   1. Choose your look — the real Simple home and NowssB home, side by side.
///   2. Listen, then speak — the practice countdown.
///   3. Your daily routine — My routine, plus the daily word reminder switch.
///
/// Shown once, on a fresh install only: [Settings.needsFirstSetup]. People
/// who already had the app before this flow existed never see it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import '../features/notifications/notif_categories.dart';
import '../features/notifications/notif_prefs.dart';

const _ink = Color(0xFF161C27);
const _pill = Color(0xFFEBE8E5);
const _dotIdle = Color(0xFF8A8D95);
const _ring = Color(0xFFD9D6D2);

TextStyle _dm(double size, FontWeight w,
        {Color color = _ink, double? height, double? spacing}) =>
    GoogleFonts.dmSans(
        fontSize: size,
        fontWeight: w,
        color: color,
        height: height,
        letterSpacing: spacing);

/// Puts the setup flow in front of [child] while it still has to be shown.
class FirstSetupGate extends StatelessWidget {
  const FirstSetupGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) =>
          Settings.instance.needsFirstSetup ? const FirstSetupScreen() : child,
    );
  }
}

class FirstSetupScreen extends StatefulWidget {
  const FirstSetupScreen({super.key});

  @override
  State<FirstSetupScreen> createState() => _FirstSetupScreenState();
}

class _FirstSetupScreenState extends State<FirstSetupScreen> {
  final _pages = PageController();
  int _page = 0;

  /// The home picked on page 1. Starts on the app's default, Simple home.
  bool _nowssbHome = Settings.instance.fashionHome;
  bool _reminder = true;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    NotifPrefs.instance.load().then((_) {
      if (mounted)
        setState(() =>
            _reminder = NotifPrefs.instance.isOn(NotifCategories.wordOfDay));
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) {
    AppHaptics.selection();
    _pages.animateToPage(page,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic);
  }

  void _next() {
    if (_page < 2) {
      _go(_page + 1);
    } else {
      _finish(nowssbHome: _nowssbHome, reminder: _reminder);
    }
  }

  /// Skip keeps the default look and leaves the reminder as it was.
  void _skip() => _finish(nowssbHome: false, reminder: null);

  Future<void> _finish(
      {required bool nowssbHome, required bool? reminder}) async {
    if (_finishing) return;
    _finishing = true;
    AppHaptics.selection();
    if (reminder != null) {
      try {
        await NotifPrefs.instance.load();
        await NotifPrefs.instance.setOn(NotifCategories.wordOfDay, reminder);
      } catch (_) {}
    }
    await Settings.instance.completeFirstSetup(nowssbHome: nowssbHome);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.white),
      child: PopScope(
        canPop: _page == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _page > 0) _go(_page - 1);
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            // Tablets: the same phone layout, centred in a phone-width column.
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: LayoutBuilder(builder: (context, box) {
                  final h = box.maxHeight;
                  final w = box.maxWidth;
                  final short = h < 640;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(9, short ? 8 : 18, 9, 0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _SkipPill(onTap: _skip),
                        ),
                      ),
                      Expanded(
                        child: PageView(
                          controller: _pages,
                          onPageChanged: (i) => setState(() => _page = i),
                          children: [
                            _PageBody(
                              visual: _LookPicker(
                                nowssb: _nowssbHome,
                                onPick: (v) {
                                  AppHaptics.selection();
                                  setState(() => _nowssbHome = v);
                                  // Apply straight away, so the choice is real
                                  // even before the flow ends.
                                  Settings.instance.setFashionHome(v);
                                },
                              ),
                              title: 'Choose your look',
                              body:
                                  'Pick the home you like best. You can change it any time in Settings.',
                            ),
                            const _PageBody(
                              visual: _PhoneShot(
                                  asset: 'assets/onboarding/practice.webp'),
                              title: 'Listen, then speak',
                              body:
                                  'Play a word and hear how it sounds. Then say it yourself, and NowssB checks your voice.',
                            ),
                            _PageBody(
                              visual: const _PhoneShot(
                                  asset: 'assets/onboarding/routine.webp'),
                              title: 'Your daily routine',
                              body:
                                  'Pick your words, put them in order and practise them every day.',
                              extra: _ReminderRow(
                                value: _reminder,
                                onChanged: (v) {
                                  AppHaptics.selection();
                                  setState(() => _reminder = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(w < 340 ? 20 : 28, 8,
                            w < 340 ? 18 : 28, short ? 10 : 24),
                        child: Row(
                          children: [
                            _Dots(page: _page, count: 3),
                            const Spacer(),
                            if (_page > 0) ...[
                              _RoundButton(
                                key: const ValueKey('setup-back'),
                                icon: Icons.arrow_back_rounded,
                                filled: false,
                                label: 'Back',
                                onTap: () => _go(_page - 1),
                              ),
                              const SizedBox(width: 14),
                            ],
                            _RoundButton(
                              key: const ValueKey('setup-next'),
                              icon: _page == 2
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              filled: true,
                              label: _page == 2 ? 'Finish' : 'Next',
                              onTap: _next,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkipPill extends StatelessWidget {
  const _SkipPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Skip setup',
      child: Material(
        color: _pill,
        borderRadius: BorderRadius.circular(40),
        child: InkWell(
          key: const ValueKey('setup-skip'),
          borderRadius: BorderRadius.circular(40),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 9, 18, 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.close_rounded, size: 18, color: _ink),
                const SizedBox(width: 6),
                Text('Skip', style: _dm(15, FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One page: the picture fills the free space at the top, the heading and
/// text sit at the bottom, left aligned, like the reference.
class _PageBody extends StatelessWidget {
  const _PageBody(
      {required this.visual,
      required this.title,
      required this.body,
      this.extra});

  final Widget visual;
  final String title;
  final String body;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final side = w < 340 ? 20.0 : 28.0;
    final narrow = w < 380;
    // Fills the page normally; on a small phone with large text, where the
    // heading and text need more room than is left, the page scrolls instead
    // of squeezing the picture or overflowing.
    return LayoutBuilder(builder: (context, box) {
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: visual is! _PhoneShot
                        ? Center(child: visual)
                        : _FitAspect(ar: 390 / 844 + 0.012, child: visual),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(side, 6, side, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: _dm(narrow ? 38 : 42, FontWeight.w700,
                              height: 1.12, spacing: -0.6)),
                      const SizedBox(height: 16),
                      Text(body,
                          style: _dm(narrow ? 15.5 : 16.5, FontWeight.w400,
                              height: 1.42)),
                      if (extra != null) ...[
                        const SizedBox(height: 14),
                        extra!
                      ],
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Sizes [child] to the largest [ar] rectangle that fits, at its real size,
/// so the phone frame's corners and shadow are never scaled up. Reports a
/// small natural height so the scrolling page only scrolls when the text
/// itself does not fit.
class _FitAspect extends StatelessWidget {
  const _FitAspect({required this.ar, required this.child});
  final double ar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomSingleChildLayout(
      delegate: _FitAspectDelegate(ar),
      child: child,
    );
  }
}

class _FitAspectDelegate extends SingleChildLayoutDelegate {
  _FitAspectDelegate(this.ar);
  final double ar;

  Size _fit(BoxConstraints c) {
    var h = c.maxHeight;
    var w = h * ar;
    if (w > c.maxWidth) {
      w = c.maxWidth;
      h = w / ar;
    }
    return Size(w, h);
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(_fit(constraints));

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
      (size.width - childSize.width) / 2, (size.height - childSize.height) / 2);

  @override
  bool shouldRelayout(_FitAspectDelegate oldDelegate) => oldDelegate.ar != ar;
}

/// A dark phone frame with a real NowssB screen inside.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.asset, this.selected = false});

  final String asset;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 390 / 844 + 0.012,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(3.5),
        decoration: BoxDecoration(
          color: const Color(0xFF0B0C0F),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFF2A2C31), width: 1),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1F000000), blurRadius: 18, offset: Offset(0, 8))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Image.asset(asset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true),
        ),
      ),
    );
  }
}

class _PhoneShot extends StatelessWidget {
  const _PhoneShot({required this.asset});
  final String asset;

  @override
  Widget build(BuildContext context) => _PhoneFrame(asset: asset);
}

/// Page 1: the two real homes side by side. Tap one to pick it.
class _LookPicker extends StatelessWidget {
  const _LookPicker({required this.nowssb, required this.onPick});

  final bool nowssb;
  final ValueChanged<bool> onPick;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            child: _LookOption(
              key: const ValueKey('setup-look-simple'),
              asset: 'assets/onboarding/home-simple.webp',
              label: 'Simple home',
              selected: !nowssb,
              onTap: () => onPick(false),
            ),
          ),
          const SizedBox(width: 22),
          Flexible(
            child: _LookOption(
              key: const ValueKey('setup-look-nowssb'),
              asset: 'assets/onboarding/home-nowssb.webp',
              label: 'NowssB home',
              selected: nowssb,
              onTap: () => onPick(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _LookOption extends StatelessWidget {
  const _LookOption(
      {super.key,
      required this.asset,
      required this.label,
      required this.selected,
      required this.onTap});

  final String asset;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              // Scale the phone down instead of overflowing when the space is
              // tight (small phones with large text).
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                    width: 180,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                                color: selected ? _ink : Colors.transparent,
                                width: 3),
                          ),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            opacity: selected ? 1 : 0.72,
                            child: _PhoneFrame(asset: asset),
                          ),
                        ),
                        Positioned(
                          right: -6,
                          top: -6,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 180),
                            scale: selected ? 1 : 0,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: _ink,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2.5),
                              ),
                              child: const Icon(Icons.check_rounded,
                                  size: 17, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    )),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: _dm(15, selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? _ink : const Color(0xFF5B5F68)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3F1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ring.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Expanded(
            child:
                Text('Daily word reminder', style: _dm(15.5, FontWeight.w600)),
          ),
          Switch.adaptive(
            key: const ValueKey('setup-reminder'),
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: _ink,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFC9C6C2),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.page, required this.count});
  final int page;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: EdgeInsets.only(right: i == count - 1 ? 0 : 7),
            width: i == page ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == page ? _ink : _dotIdle,
              borderRadius: BorderRadius.circular(7),
            ),
          ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(
      {super.key,
      required this.icon,
      required this.filled,
      required this.label,
      required this.onTap});

  final IconData icon;
  final bool filled;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: filled ? _ink : Colors.white,
        shape: CircleBorder(
            side: filled
                ? BorderSide.none
                : const BorderSide(color: Color(0xFF6B6E76), width: 1.2)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(icon, size: 26, color: filled ? Colors.white : _ink),
          ),
        ),
      ),
    );
  }
}
