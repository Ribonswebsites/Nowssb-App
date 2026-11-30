/// The look shared by the setup pages (Set up your profile, Set up NowssB
/// Earn): pure black, a calm picture at the top, a big white title with one
/// plain sentence, the fields in one frosted box, a white main button and a
/// quiet "Skip for now".
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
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

/// The whole page. [hero] sits on top (usually [SetupHero]).
class SetupScaffold extends StatelessWidget {
  const SetupScaffold({
    super.key,
    required this.hero,
    required this.title,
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
  final String title;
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
                    Text(title,
                        key: titleKey,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                    const SizedBox(height: 8),
                    Text(sentence, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 14.5, height: 1.4)),
                    const SizedBox(height: 22),
                    SetupGlassBox(children: children),
                    if (note != null) ...[
                      const SizedBox(height: 12),
                      Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.lock_outline_rounded, size: 14, color: Color(0x8CFFFFFF))),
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

/// The calm picture at the top. [avatar] sits on its lower edge.
class SetupHero extends StatelessWidget {
  const SetupHero({super.key, required this.asset, this.avatar, this.onBack});
  final String asset;
  final Widget? avatar;
  final VoidCallback? onBack;

  static const avatarSize = 96.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final h = (c.maxWidth * 0.56).clamp(150.0, 250.0);
      return SizedBox(
        height: h + (avatar == null ? 0 : avatarSize / 2),
        child: Stack(children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: h,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(fit: StackFit.expand, children: [
                Image.asset(asset, key: const Key('setup-hero-art'), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF0A0A0A))),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0x1F000000), Color(0xB3000000)],
                      stops: [0, .55, 1],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0x24FFFFFF))),
                ),
              ]),
            ),
          ),
          if (onBack != null) Positioned(top: 12, left: 12, child: AccountBackButton(onTap: onBack!)),
          if (avatar != null) Positioned(left: 0, right: 0, bottom: 0, child: Center(child: avatar!)),
        ]),
      );
    });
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
            const Icon(Icons.expand_more_rounded, size: 18, color: Color(0xB3FFFFFF)),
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
