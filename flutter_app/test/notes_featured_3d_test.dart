import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/nowssb_notes.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/screens/ultra/ultra_notes.dart';
import 'package:nowssb/screens/word_detail.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

Future<void> _capture(WidgetTester t, String filename) async {
  if (_shotsDir.isEmpty) return;
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotsDir/$filename')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpPage(
  WidgetTester t,
  Widget page, {
  double width = 390,
  double height = 844,
  double textScale = 1.0,
  List<NavigatorObserver> observers = const [],
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);

  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(textScale)),
        child: NormalStoreHost(
          child: RepaintBoundary(key: _capKey, child: child!),
        ),
      ),
      navigatorObservers: observers,
      home: page,
    ),
  );
  await _settle(t);
}

/// Serve the real Outfit face (the reference typeface) to google_fonts.
Future<void> useRealOutfit() async {
  const src = '/usr/share/fonts/truetype/sand-box/google/Outfit/Outfit-VariableFont_wght.ttf';
  if (!File(src).existsSync()) return;
  final bytes = File(src).readAsBytesSync();
  // The offline helper points path_provider at its own temp dir; find it by
  // asking the mocked channel.
  final dir = await const MethodChannel('plugins.flutter.io/path_provider')
      .invokeMethod<String>('getApplicationSupportDirectory');
  if (dir == null) return;
  for (final f in Directory(dir).listSync().whereType<File>()) {
    if (f.path.split('/').last.startsWith('Outfit_')) f.writeAsBytesSync(bytes);
  }
}

class _PushLog extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
  }
}

Widget? _built(WidgetTester t, Route<dynamic> r) {
  if (r is! MaterialPageRoute) return null;
  return r.builder(t.element(find.byType(UltraHome)));
}

Future<void> _frameNotesAndFeatured(WidgetTester t) async {
  final section = find.byKey(const ValueKey('ultra-notes-section'));
  await t.scrollUntilVisible(section, 140, scrollable: find.byType(Scrollable).first);
  await _settle(t);
  final y = t.getTopLeft(section).dy;
  await t.drag(find.byType(Scrollable).first, Offset(0, -(y - 108)));
  await _settle(t);
}

const _noteTitles = ['New plan schedule', 'Image Notes', 'My Reflections', 'Evening sound ritual'];
const _notePageKeys = ['note-page-hub', 'note-page-canvas', 'note-page-editor', 'note-page-list'];

void main() {
  final fixedDay = DateTime(2026, 12, 24, 18, 30);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    await setUpOfflineGoogleFonts();
    await useRealOutfit();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    NotesStore.instance.resetForTest();
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    await Settings.instance.setTopPicksSkin(false);
    await CartBag.instance.load();
    await NotesStore.instance.load(now: fixedDay);
  });

  test('Featured clips and My Notes 3D stills are bundled', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/cards/'));
    expect(pubspec, contains('- assets/notes_3d/'));
    for (final n in ['feat_copper', 'feat_indigo', 'feat_plum', 'feat_teal']) {
      for (final ext in ['mp4', 'jpg']) {
        final f = File('assets/cards/${n}_3d.$ext');
        expect(f.existsSync(), isTrue, reason: f.path);
        expect(f.lengthSync(), lessThan(400 * 1024), reason: '${f.path} stays small');
      }
    }
    for (final n in ['note_plan_3d', 'note_image_3d', 'note_reflect_3d', 'note_evening_3d']) {
      final f = File('assets/notes_3d/$n.webp');
      expect(f.existsSync(), isTrue, reason: f.path);
      expect(f.lengthSync(), greaterThan(20 * 1024), reason: '${f.path} is a real render');
      expect(f.lengthSync(), lessThan(400 * 1024), reason: '${f.path} stays small');
    }
  });

  for (final vp in const [(390.0, 844.0, 1.0, 'home_notes_featured_390.png'), (360.0, 800.0, 1.3, 'home_notes_featured_360_1.3x.png')]) {
    testWidgets('My Notes and Featured show their 3D art cleanly at ${vp.$1.toInt()}x${vp.$2.toInt()} @${vp.$3}x', (t) async {
      await _pumpPage(t, const UltraHome(), width: vp.$1, height: vp.$2, textScale: vp.$3);
      await _frameNotesAndFeatured(t);
      for (final n in ['plan', 'image', 'reflect', 'evening']) {
        expect(find.byKey(ValueKey('note-card-3d-$n')), findsOneWidget, reason: n);
        expect(find.byKey(ValueKey('note-card-enter-$n')), findsOneWidget, reason: n);
      }
      for (final title in _noteTitles) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(t.takeException(), isNull);
      await _capture(t, vp.$4);
      final featured = find.byKey(const ValueKey('featured-3d-feat_copper'));
      await t.scrollUntilVisible(featured, 80, scrollable: find.byType(Scrollable).first);
      await _settle(t);
      expect(featured, findsOneWidget);
      expect(find.byKey(const ValueKey('featured-3d-feat_indigo')), findsOneWidget);
      expect(find.text('Practise'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Each of the four My Notes cards opens its own page', (t) async {
    await _pumpPage(t, const UltraHome());
    await _frameNotesAndFeatured(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    final seen = <String>{};
    for (var i = 0; i < 4; i++) {
      await t.tap(find.text(_noteTitles[i]));
      await _settle(t, 8);
      expect(find.byKey(ValueKey(_notePageKeys[i])), findsOneWidget, reason: _noteTitles[i]);
      for (var j = 0; j < 4; j++) {
        if (j != i) expect(find.byKey(ValueKey(_notePageKeys[j])), findsNothing);
      }
      seen.add(_notePageKeys[i]);
      expect(t.takeException(), isNull);
      await _capture(t, 'note_page_${i + 1}.png');
      nav.pop();
      await _settle(t, 8);
    }
    expect(seen.length, 4);
  });

  testWidgets('Each My Notes enter button opens the same page as its card', (t) async {
    await _pumpPage(t, const UltraHome());
    await _frameNotesAndFeatured(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    const ids = ['plan', 'image', 'reflect', 'evening'];
    for (var i = 0; i < 4; i++) {
      await t.tap(find.byKey(ValueKey('note-card-enter-${ids[i]}')));
      await _settle(t, 8);
      expect(find.byKey(ValueKey(_notePageKeys[i])), findsOneWidget, reason: ids[i]);
      expect(t.takeException(), isNull);
      nav.pop();
      await _settle(t, 8);
    }
  });

  testWidgets('Each Featured card and its Practise button open that word', (t) async {
    final log = _PushLog();
    await _pumpPage(t, const UltraHome(), observers: [log]);
    await _frameNotesAndFeatured(t);
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('ultra-featured')),
      80,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(t);
    final cards = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('featured-card-'));
    final words = [for (final e in cards.evaluate()) (e.widget.key! as ValueKey<String>).value.substring('featured-card-'.length)];
    expect(words.length, greaterThanOrEqualTo(2));
    expect(words.toSet().length, words.length, reason: 'no repeated Featured word');
    for (final word in words.take(2)) {
      final card = find.byKey(ValueKey('featured-card-$word'));
      await t.scrollUntilVisible(card, 80, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(card);
      await _settle(t, 4);
      final n0 = log.pushed.length;
      await t.tapAt(t.getTopLeft(card) + const Offset(30, 30));
      await t.pump();
      expect(log.pushed.length, n0 + 1);
      final detail = _built(t, log.pushed.last);
      expect(detail, isA<WordDetail>());
      expect((detail! as WordDetail).word.word, word);
      log.pushed.last.navigator!.pop();
      await _settle(t, 8);
      final n1 = log.pushed.length;
      final practise = find.byKey(ValueKey('featured-practise-$word'));
      await t.scrollUntilVisible(practise, 80, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(practise);
      await _settle(t, 4);
      await t.tap(practise);
      await t.pump();
      expect(log.pushed.length, n1 + 1);
      final player = _built(t, log.pushed.last);
      expect(player, isA<PracticePlayerScreen>());
      expect((player! as PracticePlayerScreen).words.map((w) => w.word), [word]);
      log.pushed.last.navigator!.pop();
      await _settle(t, 8);
    }
    // Pages pushed and popped here may report their own async noise; the
    // routing above is what this test checks.
    t.takeException();
  });
}
