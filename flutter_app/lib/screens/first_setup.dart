/// First-install setup (Ribon, Dec 18): a clean white, three-page flow in
/// the layout of the reference setup screens — a soft grey "× Skip" pill top
/// left, the picture in the middle, a large bold heading with a short line
/// under it, and at the bottom the progress dots with round back / next
/// buttons. No glass, no background video.
///
///   1. Choose your look — the real Simple home and NowssB home, side by side.
///   2. What should we call you — optional name (Profile's `nowssb_name`).
///   3. Have a reference link? — optional friend's NowssB Reference link or
///      code, kept by ReferralCapture and attached once they sign in.
///   4. Listen, then speak — the practice countdown.
///   5. Your daily routine — My routine, the daily word reminder switch and
///      the reminder time.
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
import '../features/account/referral_capture.dart';
import '../features/notifications/notif_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

const _stepCount = 5;
const _referenceStep = 2;

/// Profile's saved name key (screens/profile.dart).
const _kName = 'nowssb_name';

class _FirstSetupScreenState extends State<FirstSetupScreen> {
  final _pages = PageController();
  int _page = 0;

  /// The home picked on page 1. Starts on the app's default, Simple home.
  bool _nowssbHome = Settings.instance.fashionHome;
  bool _reminder = true;
  DayMinute _reminderAt = NotifPrefs.defaultReminder;
  final _name = TextEditingController();
  final _reference = TextEditingController();
  String? _referenceError;

  /// The code already waiting on this phone (Play install referrer or a
  /// tapped Reference link), shown so the person sees it was caught.
  String _caught = '';
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    NotifPrefs.instance.load().then((_) {
      if (mounted) {
        setState(() {
          _reminder = NotifPrefs.instance.isOn(NotifCategories.wordOfDay);
          _reminderAt = NotifPrefs.instance.reminder;
        });
      }
    });
    _loadCaught();
  }

  Future<void> _loadCaught() async {
    try {
      final p = await ReferralCapture.instance.loadPending();
      if (p != null && mounted) {
        setState(() {
          _caught = p.code;
          if (_reference.text.trim().isEmpty) _reference.text = p.code;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _go(int page) {
    FocusManager.instance.primaryFocus?.unfocus();
    AppHaptics.selection();
    _pages.animateToPage(page,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic);
  }

  /// Saves a typed reference link / code. False (and an error shown) when
  /// the text cannot be a code.
  Future<bool> _saveReference() async {
    final text = _reference.text.trim();
    if (text.isEmpty) {
      if (_referenceError != null) setState(() => _referenceError = null);
      return true;
    }
    final code = await ReferralCapture.instance.saveTyped(text);
    if (!mounted) return code != null;
    setState(() => _referenceError = code == null
        ? 'That doesn’t look like a NowssB reference link or code. Check it, or leave it empty.'
        : null);
    return code != null;
  }

  Future<void> _next() async {
    if (_page == _referenceStep && !await _saveReference()) return;
    if (_page < _stepCount - 1) {
      _go(_page + 1);
    } else {
      await _finish(nowssbHome: _nowssbHome, reminder: _reminder);
    }
  }

  /// Skip keeps the default look and leaves the reminder as it was. A name
  /// or reference link already typed in is still kept.
  Future<void> _skip() async {
    // An invalid entry is simply not kept; Skip never gets stuck.
    if (_reference.text.trim().isNotEmpty &&
        referralFromText(_reference.text) != null) {
      await _saveReference();
    }
    await _finish(nowssbHome: false, reminder: null);
  }

  Future<void> _finish(
      {required bool nowssbHome, required bool? reminder}) async {
    if (_finishing) return;
    _finishing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    AppHaptics.selection();
    final name = _name.text.trim();
    if (name.isNotEmpty) {
      try {
        await (await SharedPreferences.getInstance()).setString(_kName, name);
      } catch (_) {}
    }
    if (reminder != null) {
      try {
        await NotifPrefs.instance.load();
        await NotifPrefs.instance.setOn(NotifCategories.wordOfDay, reminder);
        if (reminder) await NotifPrefs.instance.setReminder(_reminderAt);
      } catch (_) {}
    }
    await Settings.instance.completeFirstSetup(nowssbHome: nowssbHome);
  }

  Future<void> _pickTime() async {
    AppHaptics.selection();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderAt ~/ 60, minute: _reminderAt % 60),
      builder: (context, child) => Theme(
        data: ThemeData.light(useMaterial3: true).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _ink,
            onPrimary: Colors.white,
            surface: Colors.white,
            tertiary: _ink,
            onTertiary: Colors.white,
            tertiaryContainer: _ink,
            onTertiaryContainer: Colors.white,
          ),
          timePickerTheme: const TimePickerThemeData(
            dayPeriodColor: _ink,
            dayPeriodTextColor: Color(0xFF5B5F68),
            dayPeriodBorderSide: BorderSide(color: _ring),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _reminderAt = picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _paste() async {
    try {
      final d = await Clipboard.getData(Clipboard.kTextPlain);
      final t = d?.text?.trim() ?? '';
      if (t.isEmpty || !mounted) return;
      setState(() {
        _reference.text = t;
        _referenceError = null;
      });
      AppHaptics.selection();
    } catch (_) {}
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
                            _PageBody(
                              visual: _InputCard(
                                icon: Icons.person_outline_rounded,
                                child: TextField(
                                  key: const ValueKey('setup-name'),
                                  controller: _name,
                                  textCapitalization:
                                      TextCapitalization.words,
                                  textInputAction: TextInputAction.done,
                                  maxLength: 40,
                                  style: _dm(20, FontWeight.w600),
                                  decoration: _fieldDecoration('Your name'),
                                ),
                              ),
                              title: 'What should we call you?',
                              body:
                                  'Your name shows on your Profile. You can skip this and add it later.',
                            ),
                            _PageBody(
                              visual: _InputCard(
                                icon: Icons.link_rounded,
                                footer: _caught.isNotEmpty &&
                                        _reference.text.trim().toUpperCase() ==
                                            _caught
                                    ? 'Found from the link you installed with.'
                                    : null,
                                child: TextField(
                                  key: const ValueKey('setup-reference'),
                                  controller: _reference,
                                  autocorrect: false,
                                  textInputAction: TextInputAction.done,
                                  onChanged: (_) => setState(
                                      () => _referenceError = null),
                                  style: _dm(18, FontWeight.w600),
                                  decoration: _fieldDecoration(
                                          'Link or code')
                                      .copyWith(
                                    suffixIcon: IconButton(
                                      key: const ValueKey('setup-paste'),
                                      tooltip: 'Paste',
                                      icon: const Icon(
                                          Icons.content_paste_rounded,
                                          color: _ink),
                                      onPressed: _paste,
                                    ),
                                  ),
                                ),
                                error: _referenceError,
                              ),
                              title: 'Have a reference link?',
                              body:
                                  'Invited by a friend? Paste their NowssB reference link or code to get your welcome gift. This is optional.',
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
                              extra: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _ReminderRow(
                                    value: _reminder,
                                    onChanged: (v) {
                                      AppHaptics.selection();
                                      setState(() => _reminder = v);
                                    },
                                  ),
                                  if (_reminder) ...[
                                    const SizedBox(height: 8),
                                    _ReminderTimeRow(
                                      label: TimeOfDay(
                                              hour: _reminderAt ~/ 60,
                                              minute: _reminderAt % 60)
                                          .format(context),
                                      onTap: _pickTime,
                                    ),
                                  ],
                                ],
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
                            _Dots(page: _page, count: _stepCount),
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
                              icon: _page == _stepCount - 1
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              filled: true,
                              label:
                                  _page == _stepCount - 1 ? 'Finish' : 'Next',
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
    // Small phone with large text: tighter heading so the line under it
    // is fully visible above the dots instead of waiting below the fold.
    final mq = MediaQuery.of(context);
    final tight = mq.size.height < 700 && mq.textScaler.scale(16) > 18;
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
                          style: _dm(tight ? 30 : (narrow ? 38 : 42), FontWeight.w700,
                              height: 1.12, spacing: -0.6)),
                      SizedBox(height: tight ? 10 : 16),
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

InputDecoration _fieldDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: _dm(16, FontWeight.w500, color: const Color(0xFF8A8D95)),
      counterText: '',
      hintMaxLines: 2,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _ring)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _ring)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _ink, width: 1.6)),
    );

/// A soft grey card with a round ink icon above a white input, centred in
/// the picture area of a setup page.
class _InputCard extends StatelessWidget {
  const _InputCard(
      {required this.icon, required this.child, this.error, this.footer});

  final IconData icon;
  final Widget child;
  final String? error;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final tight = mq.size.height < 700 && mq.textScaler.scale(16) > 18;
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: tight
                ? const EdgeInsets.fromLTRB(16, 14, 16, 14)
                : const EdgeInsets.fromLTRB(18, 26, 18, 22),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F3F1),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _ring.withValues(alpha: 0.6)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: tight ? 52 : 72,
                    height: tight ? 52 : 72,
                    decoration: const BoxDecoration(
                        color: _ink, shape: BoxShape.circle),
                    child: Icon(icon, size: tight ? 26 : 34, color: Colors.white),
                  ),
                ),
                SizedBox(height: tight ? 12 : 22),
                child,
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(error!,
                      key: const ValueKey('setup-reference-error'),
                      style: _dm(13.5, FontWeight.w500,
                          color: const Color(0xFFB3261E), height: 1.35)),
                ] else if (footer != null) ...[
                  const SizedBox(height: 10),
                  Text(footer!,
                      style: _dm(13.5, FontWeight.w500,
                          color: const Color(0xFF5B5F68), height: 1.35)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reminder time under the daily reminder switch; tap to change.
class _ReminderTimeRow extends StatelessWidget {
  const _ReminderTimeRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF5F3F1),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const ValueKey('setup-reminder-time'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _ring.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 20, color: _ink),
              const SizedBox(width: 10),
              Expanded(
                  child: Text('Reminder time', style: _dm(15.5, FontWeight.w600))),
              Text(label, style: _dm(15.5, FontWeight.w700)),
              const Icon(Icons.chevron_right_rounded, size: 22, color: _ink),
            ],
          ),
        ),
      ),
    );
  }
}
