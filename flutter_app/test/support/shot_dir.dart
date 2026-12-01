import 'dart:io';

/// Where screenshot tests write their PNGs.
///
/// CI cannot write to /workspace, so the default is a folder in the system
/// temp directory. Set NWSB_SHOTS (for example /workspace/team-plan/shots)
/// to keep the renders somewhere you can look at them.
String shotDir(String name) {
  final root = Platform.environment['NWSB_SHOTS'] ??
      '${Directory.systemTemp.path}/nowssb-shots';
  return '$root/$name';
}
