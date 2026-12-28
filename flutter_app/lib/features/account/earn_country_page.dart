/// NowssB Earn setup — the payout country step.
///
/// Ribon, Dec 28: "i didn't like it in 24 dec check thier was a country
/// chose screen or 25 or 23.use that exactly". So this step is the Dec 23
/// "Select country" light slider sheet (commit 8849b533, Instagram
/// DhIx9P6FAUU slide 1), shown exactly as it is everywhere else in the app
/// through [pickCountry]: round back + ••• buttons, centred title, the
/// flag + name wheel with the arrow and fading blurred neighbours, the
/// currency pill and the black "Select <country>" bar.
///
/// Picking a country continues to the payout details. The back button, an
/// outside tap, a swipe down or system back close the sheet and go back to
/// the previous step (or leave the registration when this is the first
/// step). Every ISO country is listed (worldwide, searchable).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'account_kit.dart';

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
  bool _opened = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    if (!mounted || _opened) return;
    _opened = true;
    final picked = await pickCountry(context, selected: widget.selected.toUpperCase());
    if (!mounted || _done) return;
    _done = true;
    if (picked != null) {
      widget.onContinue(picked.code);
    } else if (widget.onBack != null) {
      widget.onBack!();
    } else {
      widget.onSkip();
    }
  }

  @override
  Widget build(BuildContext context) {
    // The sheet (with its own dimmed barrier) sits over this black host, so the
    // area around it is dark like the Dec 23 screenshots.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.black),
      child: const Scaffold(
        key: Key('earn-country-page'),
        backgroundColor: Colors.black,
      ),
    );
  }
}
