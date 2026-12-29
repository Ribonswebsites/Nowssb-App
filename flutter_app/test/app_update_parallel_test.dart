// Multi-connection update download: finishes at 100%, keeps every lane's
// bytes when one lane stalls, resumes each lane with its own Range, resumes
// the remainder on several connections when a prefix is already saved, and
// falls back to one stream when the server ignores Range.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/app_update.dart';

void main() {
  late Directory dir;
  late HttpServer server;
  final random = Random(11);
  final payload = Uint8List.fromList(List.generate(4 * 1024 * 1024 + 123, (_) => random.nextInt(256)));
  final ranges = <String>[];
  var ignoreRange = false;
  var stallLaneOnce = false;
  var stalled = false;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('nwsb_parallel_test');
    ranges.clear();
    ignoreRange = false;
    stallLaneOnce = false;
    stalled = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      if (range != null) ranges.add(range);
      final res = request.response;
      final m = RegExp(r'bytes=(\d+)-(\d*)').firstMatch(range ?? '');
      if (m == null || ignoreRange) {
        res.contentLength = payload.length;
        res.add(payload);
        await res.close();
        return;
      }
      final start = int.parse(m.group(1)!);
      final end = m.group(2)!.isEmpty ? payload.length - 1 : int.parse(m.group(2)!);
      res.statusCode = HttpStatus.partialContent;
      res.headers.set(HttpHeaders.contentRangeHeader, 'bytes $start-$end/${payload.length}');
      res.contentLength = end - start + 1;
      // Stall the lane that covers the end of the file, once, after 300 KB.
      if (stallLaneOnce && !stalled && end == payload.length - 1 && start < payload.length - 400 * 1024) {
        stalled = true;
        final socket = await res.detachSocket();
        socket.add(payload.sublist(start, start + 300 * 1024));
        await socket.flush();
        await Future<void>.delayed(const Duration(seconds: 3));
        socket.destroy();
        return;
      }
      res.add(payload.sublist(start, end + 1));
      await res.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  NwsbApkFetch fetch(File part, List<int> seen, {int lanes = 4}) => NwsbApkFetch(
        url: Uri.parse('http://127.0.0.1:${server.port}/apk'),
        part: part,
        expectedSize: payload.length,
        stallTimeout: const Duration(seconds: 1),
        lanes: lanes,
        onProgress: (received, total) {
          seen.add(received);
          expect(total, payload.length);
        },
      );

  Future<List<File>> segments(File part) async =>
      dir.listSync().whereType<File>().where((f) => f.path.startsWith('${part.path}.seg')).toList();

  test('four connections download the whole file and report progress to 100%', () async {
    final part = File('${dir.path}/a.apk.part');
    final seen = <int>[];
    await fetch(part, seen).run();
    expect(await part.readAsBytes(), payload);
    expect(ranges.length, 4);
    expect(seen.last, payload.length);
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i], greaterThanOrEqualTo(seen[i - 1]));
    }
    expect(await segments(part), isEmpty);
  });

  test('a stalled lane times out, keeps the other lanes, and resumes with its own Range', () async {
    stallLaneOnce = true;
    final part = File('${dir.path}/b.apk.part');
    final seen = <int>[];
    await expectLater(fetch(part, seen).run(), throwsA(anything));
    final kept = await segments(part);
    final keptBytes = kept.fold<int>(0, (a, f) => a + f.lengthSync());
    // Three finished lanes plus the 300 KB the stalled lane received.
    expect(keptBytes, greaterThan(payload.length * 3 ~/ 4));
    ranges.clear();
    await fetch(part, seen).run();
    expect(await part.readAsBytes(), payload);
    // Only the unfinished lane is requested again, from where it stopped.
    expect(ranges.length, 1);
    expect(ranges.single, isNot(startsWith('bytes=0-')));
    expect(seen.last, payload.length);
  });

  test('a saved prefix is kept and the rest is fetched on several connections', () async {
    final part = File('${dir.path}/c.apk.part');
    await part.writeAsBytes(payload.sublist(0, 1024 * 1024));
    final seen = <int>[];
    await fetch(part, seen).run();
    expect(await part.readAsBytes(), payload);
    expect(ranges.length, 4);
    for (final r in ranges) {
      final start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(r)!.group(1)!);
      expect(start, greaterThanOrEqualTo(1024 * 1024));
    }
    expect(seen.first, greaterThanOrEqualTo(1024 * 1024));
    expect(seen.last, payload.length);
  });

  test('a server that ignores Range falls back to one stream and still finishes', () async {
    ignoreRange = true;
    final part = File('${dir.path}/d.apk.part');
    final seen = <int>[];
    await fetch(part, seen).run();
    expect(await part.readAsBytes(), payload);
    expect(await segments(part), isEmpty);
  });

  test('a drop near the end keeps lane bytes and the next attempt finishes', () async {
    var cuts = 0;
    await server.close(force: true);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      final res = request.response;
      final m = RegExp(r'bytes=(\d+)-(\d*)').firstMatch(range ?? '');
      if (m == null) {
        res.contentLength = payload.length;
        res.add(payload);
        await res.close();
        return;
      }
      final start = int.parse(m.group(1)!);
      final end = m.group(2)!.isEmpty ? payload.length - 1 : int.parse(m.group(2)!);
      res.statusCode = HttpStatus.partialContent;
      res.headers.set(HttpHeaders.contentRangeHeader, 'bytes $start-$end/${payload.length}');
      final slice = payload.sublist(start, end + 1);
      if (slice.length > 40 * 1024) {
        cuts++;
        res.contentLength = slice.length;
        final socket = await res.detachSocket();
        socket.add(slice.sublist(0, slice.length - 16 * 1024));
        await socket.flush();
        socket.destroy();
        return;
      }
      res.add(slice);
      await res.close();
    });

    final part = File('${dir.path}/tail.apk.part');
    await expectLater(fetch(part, <int>[]).run(), throwsA(anything));
    expect(await part.exists() ? await part.length() : 0, 0);
    final saved = await NwsbApkFetch.bytesSaved(part);
    expect(saved, greaterThan(payload.length * 3 ~/ 4));
    expect(cuts, greaterThan(0));
    await fetch(part, <int>[]).run();
    expect(await part.readAsBytes(), payload);
    expect(await NwsbApkFetch.bytesSaved(part), payload.length);
  });

  test('a lane that stalls after the last byte still joins in the same attempt', () async {
    await server.close(force: true);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      final res = request.response;
      final m = RegExp(r'bytes=(\d+)-(\d*)').firstMatch(range ?? '');
      final start = m == null ? 0 : int.parse(m.group(1)!);
      final end = m == null || m.group(2)!.isEmpty ? payload.length - 1 : int.parse(m.group(2)!);
      if (m != null) {
        res.statusCode = HttpStatus.partialContent;
        res.headers.set(HttpHeaders.contentRangeHeader, 'bytes $start-$end/${payload.length}');
      }
      res.contentLength = end - start + 1;
      res.add(payload.sublist(start, end + 1));
      await res.flush();
      await Future<void>.delayed(const Duration(seconds: 3));
      try {
        await res.close();
      } catch (_) {}
    });

    final part = File('${dir.path}/hang.apk.part');
    final seen = <int>[];
    await fetch(part, seen).run();
    expect(await part.readAsBytes(), payload);
    expect(seen.last, payload.length);
  });

  test('the real published APK downloads on four connections with the manifest hash', () async {
    final client = HttpClient();
    late Map<String, dynamic> manifest;
    try {
      final request = await client.getUrl(Uri.parse(
        'https://github.com/Ribonswebsites/Nowssb-App/releases/download/nowssb-flutter-android/NowssB-Flutter-update.json',
      ));
      final response = await request.close();
      manifest = jsonDecode(await utf8.decodeStream(response)) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
    final size = manifest['apkSize'] as int;
    final sha = '${manifest['apkSha256']}'.toLowerCase();
    final part = File('${dir.path}/real.apk.part');
    final sw = Stopwatch()..start();
    await NwsbApkFetch(
      url: Uri.parse('${manifest['apkUrl']}'),
      part: part,
      expectedSize: size,
      lanes: 4,
    ).run();
    // ignore: avoid_print
    print('real 4-lane download ${sw.elapsedMilliseconds} ms, ${await part.length()} bytes');
    expect(await part.length(), size);
    expect((await sha256.bind(part.openRead()).first).toString(), sha);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
