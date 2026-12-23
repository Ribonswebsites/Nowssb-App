import 'dart:async';

import 'package:nowssb/data/settings.dart';

/// Ultra Simple is the app's default look. Most widget tests were written for
/// the Simple home with nothing saved, so they keep that start; tests about
/// the default set [Settings.defaultNormalLook] back to 1 themselves.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Settings.defaultNormalLook = 0;
  await testMain();
}
