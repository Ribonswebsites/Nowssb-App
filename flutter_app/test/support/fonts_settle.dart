import 'package:flutter_test/flutter_test.dart';

/// Fonts loaded during a test (google_fonts, FontLoader) finish in real time,
/// and the engine then sends a fonts-changed message that schedules one
/// relayout frame. If that lands after the test's last pump, the test fails
/// with "An animation is still running even after the widget tree was
/// disposed". Call this at the end of such a test: it gives the loads a
/// moment of real time, lets the message arrive and runs that frame.
Future<void> letFontsLand(WidgetTester t) async {
  await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)));
  await t.pump();
  await t.pump();
}
