import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/word_audio_resolver.dart';

Uint8List _fakeM4a([int size = 256]) {
  final b = Uint8List(size);
  // 4-byte box size + 'ftyp' + 'M4A '
  b[3] = 24;
  b.setRange(4, 8, utf8.encode('ftyp'));
  b.setRange(8, 12, utf8.encode('M4A '));
  for (var i = 12; i < size; i++) {
    b[i] = i & 0xFF;
  }
  return b;
}

Uint8List _fakeWav([int size = 256]) {
  final b = Uint8List(size);
  b.setRange(0, 4, utf8.encode('RIFF'));
  b.setRange(8, 12, utf8.encode('WAVE'));
  b.setRange(12, 16, utf8.encode('fmt '));
  return b;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late WordAudioResolver resolver;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('nwsb_audio_resolver_test_');
    resolver = WordAudioResolver.instance;
    resolver.resetForTest();
    resolver.debugCacheDir = tempDir;
    resolver.debugBundleLoader = (_) async => null;
  });

  tearDown(() {
    resolver.resetForTest();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('resolves R2 primary URL and Pages fallback URL for .m4a and .wav', () {
    final m4aUrls = resolver.candidateUrls('asset:assets/words/ohayo/ohayo_stage1_music.m4a');
    expect(m4aUrls.map((u) => u.toString()).toList(), [
      'https://media.nowssb.com/words/ohayo/ohayo_stage1_music.m4a',
      'https://nowssb.com/assets/words/ohayo/ohayo_stage1_music.m4a',
    ]);

    final wavUrls = resolver.candidateUrls('assets/words/pitta/pitta_stage2_ref_clean.wav');
    expect(wavUrls.map((u) => u.toString()).toList(), [
      'https://media.nowssb.com/words/pitta/pitta_stage2_ref_clean.wav',
      'https://nowssb.com/assets/words/pitta/pitta_stage2_ref_clean.wav',
    ]);

    expect(WordAudioResolver.isWordAudioAsset('asset:assets/words/ohayo/ohayo_stage1_clean.m4a'), isTrue);
    expect(WordAudioResolver.isWordAudioAsset('assets/voice/cues/count-3.mp3'), isFalse);
  });

  test('downloads from R2 primary, caches privately with .nomedia, and replays offline from cache', () async {
    final requested = <String>[];
    final payload = _fakeM4a(512);
    resolver.debugHttpGet = (uri) async {
      requested.add(uri.toString());
      if (uri.host == 'media.nowssb.com') {
        return WordAudioHttpResponse(statusCode: 200, bytes: payload, contentType: 'audio/mp4');
      }
      return WordAudioHttpResponse(statusCode: 404, bytes: Uint8List(0));
    };

    final f1 = await resolver.resolveFile('assets/words/ohayo/ohayo_stage1_music.m4a');
    expect(f1.existsSync(), isTrue);
    expect(f1.path, contains('.nwsb_audio_cache'));
    expect(f1.path, isNot(contains('ohayo')), reason: 'opaque hashed filename keeps recordings private');
    expect(File('${tempDir.path}/.nwsb_audio_cache/.nomedia').existsSync(), isTrue);
    expect(f1.readAsBytesSync(), payload);
    expect(requested, ['https://media.nowssb.com/words/ohayo/ohayo_stage1_music.m4a']);

    // Simulate offline: second call hits private cache without any HTTP call.
    resolver.debugHttpGet = (uri) async => throw const SocketException('offline');
    final f2 = await resolver.resolveFile('assets/words/ohayo/ohayo_stage1_music.m4a');
    expect(f2.path, f1.path);
  });

  test('falls back to Cloudflare Pages when R2 returns 404, and rejects HTML SPA fallback', () async {
    final requested = <String>[];
    final wavPayload = _fakeWav(384);
    resolver.debugHttpGet = (uri) async {
      requested.add(uri.toString());
      if (uri.host == 'media.nowssb.com') {
        return WordAudioHttpResponse(statusCode: 404, bytes: Uint8List(0));
      }
      return WordAudioHttpResponse(statusCode: 200, bytes: wavPayload, contentType: 'audio/wav');
    };

    final bytes = await resolver.loadBytes('assets/words/pitta/pitta_stage1_ref_clean.wav');
    expect(bytes, wavPayload);
    expect(requested, [
      'https://media.nowssb.com/words/pitta/pitta_stage1_ref_clean.wav',
      'https://nowssb.com/assets/words/pitta/pitta_stage1_ref_clean.wav',
    ]);

    // HTML 200 response must be rejected and never cached.
    resolver.debugHttpGet = (uri) async => WordAudioHttpResponse(
          statusCode: 200,
          bytes: Uint8List.fromList(utf8.encode('<!doctype html><html><body>SPA fallback</body></html>' * 4)),
          contentType: 'text/html; charset=utf-8',
        );
    await expectLater(
      resolver.resolveFile('assets/words/ananda/ananda_stage1_music.m4a'),
      throwsA(isA<WordAudioUnavailableException>()),
    );
  });

  test('loadBytesIfLocal never makes network calls', () async {
    var networkCalls = 0;
    resolver.debugHttpGet = (uri) async {
      networkCalls++;
      return WordAudioHttpResponse(statusCode: 200, bytes: _fakeWav());
    };

    final missing = await resolver.loadBytesIfLocal('assets/words/surya/surya_stage1_ref_clean.wav');
    expect(missing, isNull);
    expect(networkCalls, 0);
  });

  test('pubspec.yaml bundles zero assets/words/ folders while build-pages.mjs publishes them', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(RegExp(r'^\s*-\s*assets/words/', multiLine: true).hasMatch(pubspec), isFalse,
        reason: 'Word .m4a/.wav audio must stream from server, not bloat the APK/IPA');

    final buildPages = File('../tools/build-pages.mjs').readAsStringSync();
    expect(buildPages, contains("flutter_app', 'assets', 'words"));
  });
}
