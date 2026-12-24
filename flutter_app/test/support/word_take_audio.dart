import 'dart:io';
import 'dart:typed_data';

/// A teacher take for the fake microphone, read from the recordings kept in
/// the repository (`flutter_app/assets/words/`, served to phones from
/// Cloudflare R2 and not bundled in the APK).
///
/// Older words shipped the raw take as `<word>_stage<N>_ref.wav`. The words
/// added on Dec 24, 2026 ship only the cleaned scoring reference,
/// `<word>_stage<N>_ref_clean.wav` (same 16 kHz mono format), so that file is
/// used as the take when the raw one is not there.
String wordTakePath(String path) {
  if (File(path).existsSync()) return path;
  if (path.endsWith('_ref.wav')) {
    final clean = path.replaceFirst(RegExp(r'_ref\.wav$'), '_ref_clean.wav');
    if (File(clean).existsSync()) return clean;
  } else if (path.endsWith('_ref_clean.wav')) {
    return path;
  }
  return path;
}

/// Bytes of [wordTakePath].
Uint8List readWordTake(String path) =>
    File(wordTakePath(path)).readAsBytesSync();
