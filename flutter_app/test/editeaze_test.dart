import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/screens/normal/calm_v3.dart';
import 'package:nowssb/screens/normal/calm_hero.dart';
import 'package:nowssb/screens/profile_mind.dart';
import 'package:nowssb/widgets/editeaze.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fake_video_platform.dart';
import 'package:nowssb/media/video_pool.dart';

const _slides = [
  EzSlide(image: 'assets/store/nowssb-store-mark.png', title: 'A'),
  EzSlide(image: 'assets/store/nowssb-store-mark.png', title: 'B'),
  EzSlide(image: 'assets/store/nowssb-store-mark.png', title: 'C'),
];

/// Any dot / page indicator widget, by type or by name.
final _indicators = find.byWidgetPredicate((w) {
  final n = w.runtimeType.toString().toLowerCase();
  return w is TabPageSelector || w is TabPageSelectorIndicator || n.contains('indicator') && !n.contains('progress') && !n.contains('overscroll') || n.contains('dot');
});

Future<void> _pumpCarousel(WidgetTester t) async {
  t.view.physicalSize = const Size(360, 700);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(
      home: Scaffold(body: Padding(padding: EdgeInsets.all(16), child: EzOrangeCarousel(slides: _slides, height: 300)))));
}

EzOrangeCarouselState _state(WidgetTester t) => t.state(find.byType(EzOrangeCarousel));

void main() {
  // The hero film cards are videos: fake player, no pool deadlines.
  setUpAll(() {
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  SharedPreferences.setMockInitialValues({});

  testWidgets('carousel: swipe moves, no dots or indicators anywhere', (t) async {
    await _pumpCarousel(t);
    expect(_state(t).index, 0);
    await t.fling(find.byKey(const ValueKey('ez-carousel')), const Offset(-250, 0), 1200);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(_state(t).index, 1);
    await t.drag(find.byKey(const ValueKey('ez-carousel')), const Offset(260, 0));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(_state(t).index, 0);
    expect(_indicators, findsNothing);
    expect(find.byType(PageView), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('carousel auto-rotates and pauses while touched', (t) async {
    await _pumpCarousel(t);
    await t.pump(const Duration(milliseconds: 4100));
    await t.pumpAndSettle();
    expect(_state(t).index, 1, reason: 'auto-advanced');
    final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('ez-carousel'))));
    expect(_state(t).held, isTrue);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(_state(t).index, 1, reason: 'paused while held');
    await g.up();
    await t.pump(const Duration(seconds: 3));
    expect(_state(t).held, isFalse);
    await t.pump(const Duration(milliseconds: 4100));
    await t.pumpAndSettle();
    expect(_state(t).index, 2, reason: 'resumed after release');
  });

  testWidgets('split strip: handle drags, tiles and Add more tap', (t) async {
    var left = 0, right = 0, add = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Padding(
                padding: const EdgeInsets.all(16),
                child: EzSplitStrip(
                  left: EzTile(image: 'assets/store/nowssb-store-mark.png', label: 'Her path', onTap: () => left++),
                  right: EzTile(image: 'assets/store/nowssb-store-mark.png', label: 'His path', onTap: () => right++),
                  onAdd: () => add++,
                )))));
    final before = t.getTopLeft(find.byKey(const ValueKey('ez-split-handle'))).dx;
    await t.drag(find.byKey(const ValueKey('ez-split-handle')), const Offset(60, 0));
    await t.pump();
    expect(t.getTopLeft(find.byKey(const ValueKey('ez-split-handle'))).dx, greaterThan(before + 20));
    await t.tap(find.text('Her path'));
    await t.tap(find.text('His path'));
    await t.tap(find.byKey(const ValueKey('ez-add-more')));
    expect([left, right, add], [1, 1, 1]);
    expect(_indicators, findsNothing);
  });

  testWidgets('Normal home hero is the mixed photo carousel and swipes', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: CalmToday()))));
    await t.pump(const Duration(milliseconds: 300));
    final hero = find.byKey(const ValueKey('cv3-ez-hero'));
    expect(hero, findsOneWidget);
    final s = t.state<HeroCarouselState>(find.byKey(const ValueKey('hero-mixed')));
    await t.fling(hero, const Offset(-250, 0), 1200);
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(s.index, 1);
    expect(_indicators, findsNothing);
    // Only the cards: no comment pill, no Today/See progress block under it.
    expect(find.byType(EzCommentPill), findsNothing);
    expect(find.text('See progress'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('hero: play opens the session, save is separate', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var opened = 0;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: CalmToday(onStart: (_, __) => opened++)))));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.bySemanticsLabel("Begin today's session").hitTestable().first);
    await t.pump();
    expect(opened, 1);
    // Save is its own button: it never opens the session. The hero is a
    // carousel and not every card carries Save, so swipe to one that does.
    final save = find.bySemanticsLabel(RegExp(r'^Saved?$')).hitTestable();
    for (var i = 0; i < 6 && save.evaluate().isEmpty; i++) {
      await t.drag(find.byType(PageView).first, const Offset(-300, 0));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
    }
    await t.tap(find.bySemanticsLabel(RegExp(r'^Saved?$')).hitTestable().first);
    await t.pump(const Duration(milliseconds: 50));
    expect(opened, 1);
    // No routine words in this test library: Save keeps the session itself,
    // confirms it, and the icon flips to saved.
    expect(find.byKey(const ValueKey('cv3-hero-saved')), findsOneWidget);
    expect(find.textContaining('Saved "'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_rounded), findsWidgets);
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList('nwsb_saved_sessions'), isNotEmpty);
    await t.pump(const Duration(seconds: 3));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Profile mind: Focus today and the two rows show with no sessions', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: ProfileMind()))));
    await t.pump();
    expect(find.text('Focus today'), findsOneWidget);
    expect(find.byKey(const ValueKey('mind-rhythm')), findsOneWidget);
    expect(find.byKey(const ValueKey('mind-week')), findsOneWidget);
    expect(find.byKey(const ValueKey('mind-strip')), findsOneWidget);
    expect(find.text('Rhythm'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Practise now'), findsOneWidget);
  });

}
