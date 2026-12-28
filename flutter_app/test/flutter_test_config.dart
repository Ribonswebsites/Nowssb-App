import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/practice_player.dart';

/// Ultra Simple is the app's default look. Most widget tests were written for
/// the Simple home with nothing saved, so they keep that start; tests about
/// the default set [Settings.defaultNormalLook] back to 1 themselves.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Never fetch fonts over the network in tests.
  GoogleFonts.config.allowRuntimeFetching = false;
  Settings.defaultNormalLook = 1;
  // Older Player tests drive the Listening view; the Player now opens on
  // its Home. Tests about the Home set this back to 1 themselves.
  PracticePlayerScreen.initialSuiteTab = 0;
  await testMain();
}
