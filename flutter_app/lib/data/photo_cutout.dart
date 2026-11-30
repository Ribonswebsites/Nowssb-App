/// The profile photo with its background taken out, so the person stands on
/// the Progress page's glass card.
///
/// Done on the phone with ML Kit selfie segmentation
/// (google_mlkit_selfie_segmentation), once per photo: the cut-out PNG is
/// kept in the app's support folder under a hash of the photo's file
/// (path + size + date) or URL, so later opens read the saved file. The
/// default prebuilt avatar ships already cut ([kDefaultAvatarCutAsset]).
/// When segmentation is not possible (no person found, no ML Kit), [cutout]
/// returns null and the page shows the photo in a soft round fade instead.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import 'profile_photo.dart';

/// The default person on My progress: prebuilt NowssB avatar 4 (the fourth
/// of the faces Profile offers, [kPrebuiltAvatars]) with its background
/// already removed.
const kDefaultAvatarCutAsset = 'assets/profile/rails/prebuilt_avatar_4_cut.webp';

class PhotoCutout {
  PhotoCutout._();
  static final instance = PhotoCutout._();

  /// Tests: stands in for the whole cut (return a PNG path, or null for "could not").
  static Future<String?> Function({String? filePath, String? url})? debugCut;

  final _pending = <String, Future<String?>>{};

  /// Cut-out PNG for a local [filePath] or an http(s) [url]; null when the
  /// person could not be separated from the background.
  Future<String?> cutout({String? filePath, String? url}) {
    final hook = debugCut;
    if (hook != null) return hook(filePath: filePath, url: url);
    final key = _keyFor(filePath: filePath, url: url);
    if (key == null) return Future.value(null);
    return _pending[key] ??= _run(key, filePath: filePath, url: url).then((v) {
      if (v == null) _pending.remove(key); // try again next time
      return v;
    });
  }

  String? _keyFor({String? filePath, String? url}) {
    try {
      if (filePath != null && filePath.isNotEmpty) {
        if (filePath.startsWith('assets/')) return 'asset:$filePath';
        final f = File(filePath);
        if (!f.existsSync()) return null;
        final s = f.statSync();
        return 'file:$filePath:${s.size}:${s.modified.millisecondsSinceEpoch}';
      }
      if (url != null && url.startsWith('http')) return 'url:$url';
    } catch (_) {}
    return null;
  }

  Future<String?> _run(String key, {String? filePath, String? url}) async {
    try {
      final dir = Directory('${(await getApplicationSupportDirectory()).path}/photo_cutouts');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final name = sha1.convert(key.codeUnits).toString();
      final out = File('${dir.path}/$name.png');
      if (out.existsSync() && out.lengthSync() > 0) return out.path;

      // 1. The original bytes.
      Uint8List bytes;
      if (filePath != null && filePath.startsWith('assets/')) {
        bytes = (await rootBundle.load(filePath)).buffer.asUint8List();
      } else if (filePath != null && filePath.isNotEmpty) {
        bytes = await File(filePath).readAsBytes();
      } else {
        bytes = await (await DefaultCacheManager().getSingleFile(url!)).readAsBytes();
      }

      // 2. Upright and small enough to segment quickly.
      final small = await compute(_prepare, bytes);
      if (small == null) return null;
      final work = File('${dir.path}/$name.work.jpg');
      await work.writeAsBytes(small.jpg, flush: true);

      // 3. Where the person is.
      final seg = SelfieSegmenter(mode: SegmenterMode.single);
      SegmentationMask? mask;
      try {
        mask = await seg.processImage(InputImage.fromFilePath(work.path));
      } finally {
        unawaited(seg.close());
        unawaited(work.delete().then((_) {}, onError: (_) {}));
      }
      if (mask == null) return null;

      // 4. Person kept, background clear.
      final png = await compute(_compose, _ComposeJob(small.jpg, mask.width, mask.height, Float32List.fromList(mask.confidences)));
      if (png == null) return null;
      await out.writeAsBytes(png, flush: true);
      return out.path;
    } catch (e) {
      debugPrint('photo cutout: $e');
      return null;
    }
  }
}

class _Prepared {
  const _Prepared(this.jpg);
  final Uint8List jpg;
}

_Prepared? _prepare(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  var im = img.bakeOrientation(decoded);
  const maxSide = 720;
  if (math.max(im.width, im.height) > maxSide) {
    im = im.width >= im.height ? img.copyResize(im, width: maxSide) : img.copyResize(im, height: maxSide);
  }
  return _Prepared(Uint8List.fromList(img.encodeJpg(im, quality: 92)));
}

class _ComposeJob {
  const _ComposeJob(this.jpg, this.mw, this.mh, this.conf);
  final Uint8List jpg;
  final int mw;
  final int mh;
  final Float32List conf;
}

/// Alpha from the mask (soft edge), trimmed to the person. Null when the
/// mask holds no clear person (almost nothing or almost everything).
Uint8List? _compose(_ComposeJob j) {
  final src = img.decodeJpg(j.jpg);
  if (src == null || j.mw <= 0 || j.mh <= 0 || j.conf.length < j.mw * j.mh) return null;
  final w = src.width, h = src.height;
  final out = img.Image(width: w, height: h, numChannels: 4);
  var minX = w, minY = h, maxX = -1, maxY = -1, kept = 0;
  for (var y = 0; y < h; y++) {
    final my = math.min(j.mh - 1, (y * j.mh) ~/ h);
    for (var x = 0; x < w; x++) {
      final mx = math.min(j.mw - 1, (x * j.mw) ~/ w);
      final c = j.conf[my * j.mw + mx];
      // smoothstep(0.3, 0.8): a soft, clean edge.
      final t = ((c - 0.3) / 0.5).clamp(0.0, 1.0);
      final a = (t * t * (3 - 2 * t) * 255).round();
      final p = src.getPixel(x, y);
      out.setPixelRgba(x, y, p.r, p.g, p.b, a);
      if (a > 24) {
        kept++;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  final share = kept / (w * h);
  if (share < 0.04 || share > 0.96 || maxX < 0) return null;
  final pad = (math.max(w, h) * 0.02).round();
  final x0 = math.max(0, minX - pad), y0 = math.max(0, minY - pad);
  final x1 = math.min(w - 1, maxX + pad), y1 = math.min(h - 1, maxY + pad);
  final cut = img.copyCrop(out, x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1);
  return Uint8List.fromList(img.encodePng(cut, level: 6));
}

/// What the Progress hero shows for the current profile photo.
sealed class CutoutSource {
  const CutoutSource();
}

/// The bundled default, already cut.
class CutoutDefault extends CutoutSource {
  const CutoutDefault();
}

/// The user's own photo: [filePath] or [url].
class CutoutPhoto extends CutoutSource {
  const CutoutPhoto({this.filePath, this.url});
  final String? filePath;
  final String? url;
}

CutoutSource currentCutoutSource([ProfilePhoto? p]) {
  final photo = p ?? ProfilePhoto.instance;
  final path = photo.filePath;
  if (path != null && path != kDefaultAvatarAsset) return CutoutPhoto(filePath: path);
  final url = photo.networkUrl;
  if (url != null) return CutoutPhoto(url: url);
  return const CutoutDefault();
}
