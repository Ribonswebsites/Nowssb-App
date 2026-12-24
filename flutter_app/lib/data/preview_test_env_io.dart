import 'dart:io' show Platform;

/// True inside `flutter test` (the test runner sets FLUTTER_TEST=true).
bool get runningInFlutterTest => Platform.environment['FLUTTER_TEST'] == 'true';
