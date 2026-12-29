import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/earn/earn_v2_page.dart';
import 'package:nowssb/screens/intro_guide.dart';
import 'package:nowssb/screens/player_guide.dart' show kPlayerGuideSeenKey;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadInter() async {
  for (final name in [
    'Inter-ExtraLight.ttf',
    'Inter-Light.ttf',
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
  ]) {
    final f = File('assets/fonts/$name');
    if (!f.existsSync()) continue;
    final bytes = ByteData.sublistView(f.readAsBytesSync());
    await (FontLoader('Inter')..addFont(Future.value(bytes))).load();
  }
}

Future<void> _shot(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('intro-shot')),
  );
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    IntroGuideSeen.debugShow = null;
    await _loadInter();
  });

  tearDown(() {
    IntroGuideSeen.debugShow = null;
  });

  testWidgets('earn guide shows once, then stays away, and can be reset', (tester) async {
    IntroGuideSeen.debugShow = true;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: NowssbEarnV2Page()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(IntroGuideScreen), findsOneWidget);
    expect(find.text('SHARE'), findsOneWidget);
    expect(find.text('1 of 4'), findsOneWidget);

    // Finish all four pages with the slide control.
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('intro-guide-slide')));
      await tester.pumpAndSettle();
    }
    expect(find.byType(IntroGuideScreen), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kEarnGuideSeenKey), isTrue);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpWidget(const MaterialApp(home: NowssbEarnV2Page()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(IntroGuideScreen), findsNothing);

    await IntroGuideSeen.reset(kEarnGuideSeenKey);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpWidget(const MaterialApp(home: NowssbEarnV2Page()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(IntroGuideScreen), findsOneWidget);
  });

  testWidgets('player guide shows the reel intro and records that it was seen', (tester) async {
    var done = false;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: IntroGuideScreen(
        pages: kPlayerGuidePages,
        seenKey: kPlayerGuideSeenKey,
        onDone: () => done = true,
      ),
    ));
    await tester.pump();
    expect(find.text('LISTEN'), findsOneWidget);
    expect(find.text('1 of 4'), findsOneWidget);

    // Back on the first page closes the guide.
    await tester.tap(find.byKey(const ValueKey('intro-guide-back')));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kPlayerGuideSeenKey), isTrue);
  });

  testWidgets('system back steps to the previous intro page first', (tester) async {
    var done = false;
    await tester.pumpWidget(MaterialApp(
      home: IntroGuideScreen(
        pages: kPlayerGuidePages,
        seenKey: kPlayerGuideSeenKey,
        onDone: () => done = true,
      ),
    ));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('intro-guide-slide')));
    await tester.pumpAndSettle();
    expect(find.text('2 of 4'), findsOneWidget);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(find.text('1 of 4'), findsOneWidget);
    expect(done, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(done, isTrue);
  });

  testWidgets('render earn and player intro pages', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Directory('/workspace/intro-guides').createSync(recursive: true);

    Future<void> render(List<IntroGuidePage> pages, String prefix) async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const ValueKey('intro-shot'),
          child: IntroGuideScreen(pages: pages, onDone: () {}),
        ),
      ));
      await tester.pump();
      await tester.runAsync(() async {
        for (final p in pages) {
          await precacheImage(AssetImage(p.background), tester.element(find.byType(IntroGuideScreen)));
          await precacheImage(AssetImage(p.capsule), tester.element(find.byType(IntroGuideScreen)));
        }
      });
      await tester.pump();
      debugPrint('RENDER $prefix texts: ${tester.widgetList<Text>(find.byType(Text)).map((t)=>t.data).toList()}');
      for (var i = 0; i < pages.length; i++) {
        await tester.runAsync(() => _shot(tester, '/workspace/intro-guides/${prefix}-${i + 1}-390x844.png'));
        if (i < pages.length - 1) {
          await tester.tap(find.byKey(const ValueKey('intro-guide-slide')));
          await tester.pumpAndSettle();
        }
      }
    }

    await render(kEarnGuidePages, 'earn-intro');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await render(kPlayerGuidePages, 'player-intro');
  });
}
