/// The look shared by the setup pages (Set up your profile, Set up NowssB
/// Earn): pure black, the Today's Trending banner at the top, a big white title with one
/// plain sentence, the fields in one frosted box, a white main button and a
/// quiet "Skip for now".
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../media/nwsb_video.dart';
import '../../widgets/home_parts.dart' show TrendBannerLockup;
import 'account_kit.dart';
import 'countries.dart';

const setupInputStyle = TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600);

InputDecoration setupInputDecoration(String hint) => InputDecoration(
      isDense: true,
      isCollapsed: true,
      border: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      hintText: hint,
      hintMaxLines: 2,
      hintStyle: const TextStyle(color: Color(0x59FFFFFF), fontSize: 16, fontWeight: FontWeight.w500),
    );

/// The whole page. [hero] sits on top (usually [SetupBanner]).
class SetupScaffold extends StatelessWidget {
  const SetupScaffold({
    super.key,
    required this.hero,
    this.title,
    required this.sentence,
    required this.children,
    required this.actionLabel,
    required this.onAction,
    this.busy = false,
    this.onSkip,
    this.skipLabel = 'Skip for now',
    this.note,
    this.error,
    this.titleKey,
    this.actionKey = const Key('setup-continue'),
    this.skipKey = const Key('setup-skip'),
  });

  final Widget hero;

  /// Big title under [hero]; null when the hero already carries it.
  final String? title;
  final String sentence;

  /// Inside the frosted box.
  final List<Widget> children;
  final String actionLabel;
  final VoidCallback onAction;
  final bool busy;
  final VoidCallback? onSkip;
  final String skipLabel;

  /// One short line under the box (with a lock).
  final String? note;

  /// A save error over the main button.
  final String? error;
  final Key? titleKey;
  final Key actionKey;
  final Key skipKey;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final pad = MediaQuery.paddingOf(context).bottom;
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      body: Stack(fit: StackFit.expand, children: [
        // A faint white light from the top: the black glass look.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(center: Alignment(0, -1.1), radius: 1.1, colors: [Color(0x1FFFFFFF), Color(0x00FFFFFF)]),
            ),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(18, top + 12, 18, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    hero,
                    const SizedBox(height: 18),
                    if (title != null) ...[
                      Text(title!,
                          key: titleKey,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                      const SizedBox(height: 8),
                    ],
                    Text(sentence, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 14.5, height: 1.4)),
                    const SizedBox(height: 22),
                    SetupGlassBox(children: children),
                    if (note != null) ...[
                      const SizedBox(height: 12),
                      Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(padding: EdgeInsets.only(top: 1), child: IconlyIcon(Icons.lock_outline_rounded, size: 14, color: Color(0x8CFFFFFF))),
                        const SizedBox(width: 6),
                        Flexible(child: Text(note!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0x8CFFFFFF), fontSize: 12.5, height: 1.35))),
                      ]),
                    ],
                  ]),
                ),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(18, 12, 18, 10 + (kb > 0 ? 0 : pad)),
            decoration: const BoxDecoration(color: Color(0xE6000000), border: Border(top: BorderSide(color: Color(0x14FFFFFF)))),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: FieldError(error!)),
                  PrimaryBar(
                    key: actionKey,
                    label: actionLabel,
                    busy: busy,
                    onTap: () {
                      AppHaptics.light();
                      onAction();
                    },
                  ),
                  if (onSkip != null)
                    QuietAction(
                      key: skipKey,
                      label: skipLabel,
                      onTap: busy
                          ? null
                          : () {
                              AppHaptics.selection();
                              onSkip!();
                            },
                    ),
                ]),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// The Fashion home's Today's Trending banner, for a setup page: the same
/// colour-changing liquid wave film, the NowssB mark top left, the page
/// title in the banner's silver gradient on the left and a short white word
/// with the NowssB bag on the wave.
class SetupBanner extends StatelessWidget {
  const SetupBanner({super.key, required this.top, required this.bottom, required this.word, this.onBack});

  /// The two title lines ("Set up" / "your profile").
  final String top;
  final String bottom;

  /// The word on the wave ("PROFILE").
  final String word;
  final VoidCallback? onBack;

  /// Today's Trending's film (its own NowssB mark, divider and wave).
  static const film = 'assets/video/7e4d709136dc254a_grok_video_2026-07-18-15-53-02_ubjx5b.mp4';

  @override
  Widget build(BuildContext context) {
    final banner = Semantics(
      header: true,
      label: '$top $bottom',
      child: ClipRRect(
        key: const Key('setup-banner'),
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            final h = c.maxHeight;
            return Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: Colors.black),
              const NwsbVideo(asset: film, fit: BoxFit.cover, slot: 'setup_kit.SetupBanner'),
              // The film's own words sit here; the page title takes their place.
              Positioned(
                left: 0,
                top: h * 0.30,
                width: w * 0.49,
                bottom: 0,
                child: ColoredBox(
                  color: Colors.black,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(w * 0.06, h * 0.02, w * 0.03, h * 0.10),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topLeft,
                        child: MediaQuery.withNoTextScaling(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            _SilverLine(top, size: w * 0.088, light: true),
                            _SilverLine(bottom, size: w * 0.088, light: false),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: w * 0.51,
                right: 0,
                top: 0,
                bottom: 0,
                child: MediaQuery.withNoTextScaling(
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: TrendBannerLockup(word: word)),
                ),
              ),
            ]);
          }),
        ),
      ),
    );
    if (onBack == null) return banner;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      AccountBackButton(onTap: onBack!),
      const SizedBox(height: 12),
      banner,
    ]);
  }
}

/// One title line in the Trending banner's silver: bright on top, a darker
/// fade on the second line.
class _SilverLine extends StatelessWidget {
  const _SilverLine(this.text, {required this.size, required this.light});
  final String text;
  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: light ? const [Color(0xFFFFFFFF), Color(0xFFBDBDBD)] : const [Color(0xFFA6A6A6), Color(0xFF4D4D4D)],
      ).createShader(r),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(color: Colors.white, fontSize: size, height: 1.12, fontWeight: FontWeight.w500, letterSpacing: -0.4),
      ),
    );
  }
}

/// The frosted box the fields sit in.
class SetupGlassBox extends StatelessWidget {
  const SetupGlassBox({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (final c in children) {
      if (spaced.isNotEmpty) spaced.add(const SizedBox(height: 10));
      spaced.add(c);
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0x24FFFFFF)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x1AFFFFFF), Color(0x0AFFFFFF), Color(0x05FFFFFF)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced),
    );
  }
}

/// One field: a small grey label (and an optional grey hint line) over the
/// input, on a black row.
class SetupField extends StatelessWidget {
  const SetupField({super.key, required this.label, required this.child, this.leading, this.error, this.optional = false, this.help});
  final String label;
  final Widget child;
  final Widget? leading;
  final String? error;
  final bool optional;

  /// One short grey line under the input.
  final String? help;

  @override
  Widget build(BuildContext context) {
    final bad = error != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: const Color(0xB3000000),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: bad ? AccountColors.errorEdge : const Color(0x1FFFFFFF)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: label),
              if (optional) const TextSpan(text: '  ·  optional', style: TextStyle(color: Color(0x66FFFFFF), fontWeight: FontWeight.w500)),
            ]),
            style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.2),
          ),
          const SizedBox(height: 6),
          if (leading == null)
            child
          else
            Row(children: [
              leading!,
              Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0x33FFFFFF)),
              Expanded(child: child),
            ]),
          if (help != null) ...[
            const SizedBox(height: 6),
            Text(help!, style: const TextStyle(color: Color(0x80FFFFFF), fontSize: 12, height: 1.35)),
          ],
        ]),
      ),
      if (bad) FieldError(error!),
    ]);
  }
}

/// The calling code ("+91") that opens the country list. Text only.
class SetupDialButton extends StatelessWidget {
  const SetupDialButton({super.key, required this.country, required this.onTap});
  final NwsbCountry? country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Calling code',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          decoration: BoxDecoration(
            color: const Color(0x1AFFFFFF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x29FFFFFF)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(country == null ? 'Code' : '+${country!.dial}', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            const IconlyIcon(Icons.expand_more_rounded, size: 18, color: Color(0xB3FFFFFF)),
          ]),
        ),
      ),
    );
  }
}

/// A row of choices (PayPal / Wise): white pill when picked, glass when not.
class SetupChoices<T> extends StatelessWidget {
  const SetupChoices({super.key, required this.options, required this.selected, required this.onPicked});
  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onPicked;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      for (var i = 0; i < options.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            button: true,
            selected: options[i].$1 == selected,
            child: GestureDetector(
              key: Key('setup-choice-${options[i].$2}'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                AppHaptics.selection();
                onPicked(options[i].$1);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: options[i].$1 == selected ? Colors.white : const Color(0x14FFFFFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: options[i].$1 == selected ? Colors.white : const Color(0x2EFFFFFF)),
                ),
                child: Text(
                  options[i].$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: options[i].$1 == selected ? Colors.black : Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}
