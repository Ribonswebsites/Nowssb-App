import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/widgets/nowssb_logo.dart';

const _shotDir = String.fromEnvironment('EARTH_EYE_SHOT');

Future<ui.Image> _capture(WidgetTester t, GlobalKey key) async {
  final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late ui.Image image;
  await t.runAsync(() async {
    image = await ro.toImage(pixelRatio: 3);
  });
  return image;
}

Future<void> _save(WidgetTester t, ui.Image image, String name) async {
  if (_shotDir.isEmpty) return;
  await t.runAsync(() async {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_shotDir/$name');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}


Future<Offset> _eyeCentroid(WidgetTester t, ui.Image image, {required bool left}) async {
  late final List<int> bytes;
  await t.runAsync(() async {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    bytes = data!.buffer.asUint8List();
  });
  final w = image.width;
  final h = image.height;
  final trans = List<bool>.filled(w * h, false);
  for (var i = 0; i < w * h; i++) {
    trans[i] = bytes[i * 4 + 3] < 40;
  }
  final outside = List<bool>.filled(w * h, false);
  final stack = <int>[];
  for (var x = 0; x < w; x++) {
    stack.add(x);
    stack.add((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    stack.add(y * w);
    stack.add(y * w + w - 1);
  }
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    if (i < 0 || i >= w * h || outside[i] || !trans[i]) continue;
    outside[i] = true;
    final x = i % w;
    final y = i ~/ w;
    if (x > 0) stack.add(i - 1);
    if (x + 1 < w) stack.add(i + 1);
    if (y > 0) stack.add(i - w);
    if (y + 1 < h) stack.add(i + w);
  }

  final eyeLike = List<bool>.filled(w * h, false);
  final seen = List<bool>.filled(w * h, false);
  for (var start = 0; start < w * h; start++) {
    if (seen[start] || !trans[start] || outside[start]) continue;
    final comp = <int>[];
    final q = <int>[start];
    seen[start] = true;
    while (q.isNotEmpty) {
      final i = q.removeLast();
      comp.add(i);
      final x = i % w;
      final y = i ~/ w;
      final next = <int>[];
      if (x > 0) next.add(i - 1);
      if (x + 1 < w) next.add(i + 1);
      if (y > 0) next.add(i - w);
      if (y + 1 < h) next.add(i + w);
      for (final j in next) {
        if (seen[j] || !trans[j] || outside[j]) continue;
        seen[j] = true;
        q.add(j);
      }
    }
    // Eye discs are large round holes; continent outlines are thin.
    if (comp.length > 180) {
      for (final i in comp) {
        eyeLike[i] = true;
      }
    }
  }

  final x0 = (w * 0.16).round();
  final x1 = (w * 0.42).round();
  final y0 = (h * 0.30).round();
  final y1 = (h * 0.78).round();
  final mid = x0 + (x1 - x0) * 0.42;
  var sx = 0.0, sy = 0.0, n = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final i = y * w + x;
      if (!trans[i] || outside[i] || !eyeLike[i]) continue;
      if (left ? x < mid : x >= mid) {
        sx += x;
        sy += y;
        n++;
      }
    }
  }
  if (n == 0) return Offset.zero;
  return Offset(sx / n, sy / n);
}

void main() {
  test('Earth eye loop glances left, then right, then jumps and wiggles', () {
    final rest = EarthEyeMotion.poseAt(0.02);
    expect(rest.gazeX, closeTo(0, 0.01));
    expect(rest.jumpY, closeTo(0, 0.01));
    expect(rest.isRest, isTrue);

    final left = EarthEyeMotion.poseAt(0.26);
    expect(left.gazeX, lessThan(-8));
    expect(left.jumpY, closeTo(0, 0.01));

    final right = EarthEyeMotion.poseAt(0.50);
    expect(right.gazeX, greaterThan(8));
    expect(right.jumpY, closeTo(0, 0.01));

    final jump = EarthEyeMotion.poseAt(0.705);
    expect(jump.jumpY, lessThan(-2));
    expect(jump.tilt.abs(), greaterThan(0.02));

    final end = EarthEyeMotion.poseAt(0.96);
    expect(end.isRest, isTrue);
  });

  testWidgets('Earth eyes move left, right, and jump on the wordmark', (t) async {
    t.view.physicalSize = const Size(900, 240);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    Future<Offset> pumpAt(double progress, String name) async {
      final key = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: RepaintBoundary(
                key: key,
                child: NowssBLogo(height: 72, progress: progress),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1200)));
      await t.pump();
      final image = await _capture(t, key);
      await _save(t, image, name);
      return _eyeCentroid(t, image, left: true);
    }

    final center = await pumpAt(0.02, 'earth_center.png');
    final left = await pumpAt(0.26, 'earth_left.png');
    final right = await pumpAt(0.50, 'earth_right.png');
    final jump = await pumpAt(0.78, 'earth_jump_wiggle.png');

    expect(center.dx, greaterThan(0));
    expect(left.dx, lessThan(center.dx - 4));
    expect(right.dx, greaterThan(center.dx + 4));
    expect(jump.dy, lessThan(center.dy - 3));

    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });

  testWidgets('reduce motion keeps the Earth eyes still and settles', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Center(child: NowssBLogo(height: 32))),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nowssb-header-logo')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
