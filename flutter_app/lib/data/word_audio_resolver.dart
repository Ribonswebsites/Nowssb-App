/// Resolves word audio (.m4a stage tracks and .wav pronunciation references)
/// from Cloudflare R2 (with Cloudflare Pages fallback) into an app-private
/// cache directory so the APK/IPA stays lightweight (~35–50 MB) while every
/// word plays seamlessly and works offline once heard.
///
/// Privacy & non-exportability:
/// - Cached files live exclusively under the OS app-private support directory
///   (`<ApplicationSupportDirectory>/.nwsb_audio_cache/`) with opaque SHA-256
///   filenames and a `.nomedia` marker so media scanners and file pickers
///   never index or expose recordings.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Thrown when a word audio file is not yet cached locally and cannot be
/// fetched from the server (e.g. device is offline).
class WordAudioUnavailableException implements Exception {
  const WordAudioUnavailableException(this.message, [this.assetPath]);
  final String message;
  final String? assetPath;

  @override
  String toString() => 'WordAudioUnavailableException($assetPath): $message';
}

/// Minimal HTTP response used by [WordAudioResolver.debugHttpGet].
@visibleForTesting
class WordAudioHttpResponse {
  const WordAudioHttpResponse({
    required this.statusCode,
    required this.bytes,
    this.contentType = '',
  });
  final int statusCode;
  final Uint8List bytes;
  final String contentType;
}

class WordAudioResolver {
  WordAudioResolver._();
  static final WordAudioResolver instance = WordAudioResolver._();

  /// Primary CDN: Ribon's Cloudflare R2 media bucket.
  static const String defaultR2BaseUrl = String.fromEnvironment(
    'NOWSSB_WORD_AUDIO_BASE_URL',
    defaultValue: 'https://media.nowssb.com/words',
  );

  /// Automatic fallback: Cloudflare Pages static host.
  static const String defaultFallbackBaseUrl = String.fromEnvironment(
    'NOWSSB_WORD_AUDIO_FALLBACK_URL',
    defaultValue: 'https://nowssb.com/assets/words',
  );

  static const String _cacheFolderName = '.nwsb_audio_cache';

  final Map<String, Future<File>> _inFlight = {};
  Directory? _resolvedCacheDir;

  /// Test hooks (all null in production).
  @visibleForTesting
  Directory? debugCacheDir;

  @visibleForTesting
  Future<WordAudioHttpResponse?> Function(Uri uri)? debugHttpGet;

  @visibleForTesting
  Future<ByteData?> Function(String assetPath)? debugBundleLoader;

  @visibleForTesting
  String? debugR2BaseUrl;

  @visibleForTesting
  String? debugFallbackBaseUrl;

  @visibleForTesting
  void resetForTest() {
    _inFlight.clear();
    _resolvedCacheDir = null;
    debugCacheDir = null;
    debugHttpGet = null;
    debugBundleLoader = null;
    debugR2BaseUrl = null;
    debugFallbackBaseUrl = null;
  }

  /// Strips a leading `asset:` scheme and any leading slashes.
  static String normalizeAssetPath(String raw) {
    var s = raw.trim();
    if (s.startsWith('asset:')) s = s.substring('asset:'.length);
    while (s.startsWith('/')) {
      s = s.substring(1);
    }
    return s;
  }

  /// True when [raw] points to a word audio file under `assets/words/`.
  static bool isWordAudioAsset(String raw) {
    final norm = normalizeAssetPath(raw);
    return norm.startsWith('assets/words/');
  }

  /// Relative path under `words/` (e.g. `ohayo/ohayo_stage1_music.m4a`).
  static String relativeWordPath(String raw) {
    final norm = normalizeAssetPath(raw);
    if (norm.startsWith('assets/words/')) {
      return norm.substring('assets/words/'.length);
    }
    return norm;
  }

  /// Ordered remote URLs to try for [raw]: R2 primary first, Pages fallback second.
  List<Uri> candidateUrls(String raw) {
    final rel = relativeWordPath(raw);
    if (rel.isEmpty) return const [];
    final encodedRel = rel.split('/').where((s) => s.isNotEmpty).map(Uri.encodeComponent).join('/');
    final primary = (debugR2BaseUrl ?? defaultR2BaseUrl).replaceAll(RegExp(r'/+$'), '');
    final fallback = (debugFallbackBaseUrl ?? defaultFallbackBaseUrl).replaceAll(RegExp(r'/+$'), '');
    final out = <Uri>[];
    if (primary.isNotEmpty) out.add(Uri.parse('$primary/$encodedRel'));
    if (fallback.isNotEmpty && fallback != primary) {
      out.add(Uri.parse('$fallback/$encodedRel'));
    }
    return out;
  }

  static String _extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return '';
    return path.substring(dot + 1).toLowerCase();
  }

  /// Opaque deterministic cache filename so recordings cannot be identified
  /// by word name even if the private folder is inspected.
  static String cacheFileNameFor(String raw) {
    final norm = normalizeAssetPath(raw);
    final ext = _extensionOf(norm);
    final digest = sha256.convert(utf8.encode(norm)).toString();
    return ext.isEmpty ? digest : '$digest.$ext';
  }

  /// Rejects empty bodies, HTML SPA fallback pages, and truncated/corrupt files.
  static bool isValidAudioBytes(Uint8List bytes, String ext) {
    if (bytes.length < 64) return false;
    if (bytes[0] == 0x3C || bytes[0] == 0x7B) return false;
    switch (ext.toLowerCase()) {
      case 'wav':
        return bytes.length >= 44 &&
            bytes[0] == 0x52 &&
            bytes[1] == 0x49 &&
            bytes[2] == 0x46 &&
            bytes[3] == 0x46 &&
            bytes[8] == 0x57 &&
            bytes[9] == 0x41 &&
            bytes[10] == 0x56 &&
            bytes[11] == 0x45;
      case 'm4a':
      case 'mp4':
      case 'aac':
        return bytes.length >= 12 &&
            bytes[4] == 0x66 &&
            bytes[5] == 0x74 &&
            bytes[6] == 0x79 &&
            bytes[7] == 0x70;
      case 'mp3':
        final isId3 = bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33;
        final isSync = bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0;
        return isId3 || isSync;
      default:
        return true;
    }
  }

  Future<Directory> _cacheDir() async {
    if (debugCacheDir != null) {
      final d = Directory('${debugCacheDir!.path}/$_cacheFolderName');
      if (!await d.exists()) await d.create(recursive: true);
      await _ensureNoMedia(d);
      return d;
    }
    if (_resolvedCacheDir != null) return _resolvedCacheDir!;
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/$_cacheFolderName');
    if (!await dir.exists()) await dir.create(recursive: true);
    await _ensureNoMedia(dir);
    _resolvedCacheDir = dir;
    return dir;
  }

  Future<void> _ensureNoMedia(Directory dir) async {
    try {
      final marker = File('${dir.path}/.nomedia');
      if (!await marker.exists()) {
        await marker.writeAsBytes(const [], flush: true);
      }
    } catch (_) {}
  }

  Future<File> _cacheFileFor(String normalizedPath) async {
    final dir = await _cacheDir();
    return File('${dir.path}/${cacheFileNameFor(normalizedPath)}');
  }

  Future<Uint8List?> _tryReadBundled(String normalizedPath) async {
    try {
      final data = debugBundleLoader != null
          ? await debugBundleLoader!(normalizedPath)
          : await rootBundle.load(normalizedPath);
      if (data != null) {
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      }
    } catch (_) {}
    // In flutter_test runs (when no HTTP/bundle mock is active), allow reading
    // repo-local word audio from disk so pronunciation tests keep working
    // without bundling 124 MB into pubspec.yaml.
    if (debugHttpGet == null &&
        debugBundleLoader == null &&
        Platform.environment.containsKey('FLUTTER_TEST')) {
      try {
        final f = File(normalizedPath);
        if (await f.exists()) return await f.readAsBytes();
      } catch (_) {}
    }
    return null;
  }

  Future<File> _writeAtomically(File target, Uint8List bytes) async {
    final tmp = File('${target.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    try {
      return await tmp.rename(target.path);
    } catch (_) {
      if (await target.exists()) {
        try {
          await tmp.delete();
        } catch (_) {}
        return target;
      }
      await target.writeAsBytes(bytes, flush: true);
      try {
        await tmp.delete();
      } catch (_) {}
      return target;
    }
  }

  Future<bool> _isCachedFileValid(File f, String ext) async {
    try {
      if (!await f.exists()) return false;
      final len = await f.length();
      if (len < 64) return false;
      final raf = await f.open();
      try {
        final head = await raf.read(64);
        return isValidAudioBytes(head, ext);
      } finally {
        await raf.close();
      }
    } catch (_) {
      return false;
    }
  }

  /// Resolves [assetPath] to a local app-private [File], downloading once from
  /// Cloudflare R2 (or Pages fallback) when not yet cached.
  Future<File> resolveFile(
    String assetPath, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final norm = normalizeAssetPath(assetPath);
    final ext = _extensionOf(norm);

    final cached = await _cacheFileFor(norm);
    if (await _isCachedFileValid(cached, ext)) {
      return cached;
    }

    final existing = _inFlight[norm];
    if (existing != null) return existing;

    final future = _fetchAndCache(norm, ext, cached, timeout);
    _inFlight[norm] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight[norm], future)) {
        _inFlight.remove(norm);
      }
    }
  }

  Future<File> _fetchAndCache(
    String norm,
    String ext,
    File cached,
    Duration timeout,
  ) async {
    final bundledBytes = await _tryReadBundled(norm);
    if (bundledBytes != null && isValidAudioBytes(bundledBytes, ext)) {
      return _writeAtomically(cached, bundledBytes);
    }

    final urls = candidateUrls(norm);
    for (final uri in urls) {
      try {
        final resp = await _httpGet(uri, timeout);
        if (resp == null || resp.statusCode != 200) continue;
        final ct = resp.contentType.toLowerCase();
        if (ct.contains('text/html') || ct.contains('application/json')) continue;
        if (!isValidAudioBytes(resp.bytes, ext)) continue;
        return await _writeAtomically(cached, resp.bytes);
      } catch (_) {
        // Try next candidate URL.
      }
    }

    throw WordAudioUnavailableException(
      'Connect to the internet once to load this word’s audio, then it plays offline.',
      norm,
    );
  }

  Future<WordAudioHttpResponse?> _httpGet(Uri uri, Duration timeout) async {
    if (debugHttpGet != null) {
      return debugHttpGet!(uri);
    }
    final res = await http.get(uri).timeout(timeout);
    return WordAudioHttpResponse(
      statusCode: res.statusCode,
      bytes: res.bodyBytes,
      contentType: res.headers['content-type'] ?? '',
    );
  }

  /// Loads [assetPath] bytes (bundled -> private cache -> server download).
  Future<Uint8List> loadBytes(
    String assetPath, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final norm = normalizeAssetPath(assetPath);
    final ext = _extensionOf(norm);

    final bundled = await _tryReadBundled(norm);
    if (bundled != null && isValidAudioBytes(bundled, ext)) {
      return bundled;
    }

    final file = await resolveFile(norm, timeout: timeout);
    return file.readAsBytes();
  }

  /// Loads [assetPath] bytes ONLY if already available locally (bundled or
  /// cached on device). Never triggers a network download.
  Future<Uint8List?> loadBytesIfLocal(String assetPath) async {
    final norm = normalizeAssetPath(assetPath);
    final ext = _extensionOf(norm);

    final bundled = await _tryReadBundled(norm);
    if (bundled != null && isValidAudioBytes(bundled, ext)) {
      return bundled;
    }

    try {
      final cached = await _cacheFileFor(norm);
      if (await _isCachedFileValid(cached, ext)) {
        return await cached.readAsBytes();
      }
    } catch (_) {}
    return null;
  }

  /// Best-effort background download into the app-private cache. Never throws.
  Future<void> prefetch(String assetPath) async {
    if (!isWordAudioAsset(assetPath)) return;
    try {
      await resolveFile(assetPath);
    } catch (_) {}
  }
}
