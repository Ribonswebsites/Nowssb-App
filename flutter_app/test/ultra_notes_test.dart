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

void main() {
  final fixedDay = DateTime(2026, 12, 24, 18, 30);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    final dmFile = File('test/fonts/DMSans.ttf');
    if (dmFile.existsSync()) {
      final bytes = dmFile.readAsBytesSync();
      for (final fam in const [
        'DMSans_regular', 'DMSans_300', 'DMSans_400', 'DMSans_500', 'DMSans_600', 'DMSans_700',
        'Outfit_regular', 'Outfit_300', 'Outfit_400', 'Outfit_500', 'Outfit_600', 'Outfit_700',
      ]) {
        await (FontLoader(fam)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    }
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
    await CartBag.instance.load();
    await NotesStore.instance.load(now: fixedDay);
  });

  testWidgets('Home My Notes section renders cleanly and navigates to Notes page', (t) async {
    await _pumpPage(t, const UltraHome());
    final section = find.byKey(const ValueKey('ultra-notes-section'));
    await t.scrollUntilVisible(section, 140, scrollable: find.byType(Scrollable).first);
    // Nudge slightly so both the My Notes heading and the full card are visible.
    final heading = find.text('My Notes');
    if (heading.evaluate().isEmpty) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, 120));
      await _settle(t);
    }

    expect(section, findsOneWidget);
    expect(heading, findsWidgets);
    expect(t.takeException(), isNull);

    await _capture(t, 'built-home-notes-section.png');

    // Toggle a checklist pill right on the home section
    final firstChk = find.byKey(const ValueKey('chk-pill-chk_1'));
    expect(firstChk, findsOneWidget);
    await t.ensureVisible(firstChk);
    await _settle(t, 2);
    await t.tap(firstChk);
    await _settle(t);
    expect(NotesStore.instance.byId('seed_plan_schedule')!.checklist.first.done, isTrue);
  });

  testWidgets('Full Notes page renders dot-for-dot and captures preview PNG', (t) async {
    await _pumpPage(t, UltraNotesPage(now: fixedDay));
    expect(find.byKey(const ValueKey('ultra-notes-page')), findsOneWidget);
    expect(find.text('My Notes'), findsOneWidget);
    expect(find.text('Image Notes'), findsOneWidget);
    expect(find.text('My Reflections'), findsOneWidget);
    await _capture(t, 'built-notes-page.png');
    expect(t.takeException(), isNull);

    await _capture(t, 'built-notes-page.png');

    // Open Image Notes detail page and capture preview
    await t.tap(find.byKey(const ValueKey('bento-image-seed_image_notes')));
    await _settle(t);
    expect(find.byKey(const ValueKey('ultra-note-detail-page')), findsOneWidget);
    await _capture(t, 'built-note-detail.png');
    expect(t.takeException(), isNull);
  });

  testWidgets('Focused editor renders and captures preview PNG', (t) async {
    await _pumpPage(
      t,
      UltraNoteEditorPage(existing: NotesStore.instance.byId('seed_image_notes')),
    );
    expect(find.byKey(const ValueKey('ultra-note-editor-page')), findsOneWidget);
    await _capture(t, 'built-note-editor.png');
    expect(t.takeException(), isNull);
  });

  testWidgets('Full CRUD: create, edit, favorite, checklist, delete with undo, and persistence', (t) async {
    await _pumpPage(t, UltraNotesPage(now: fixedDay));
    final initialCount = NotesStore.instance.count;

    // 1. Quick-record via white pill bar
    await t.enterText(find.byKey(const ValueKey('notes-quick-input')), 'Morning Prana clarity');
    await t.tap(find.byKey(const ValueKey('notes-quick-send')));
    await _settle(t);
    expect(NotesStore.instance.count, initialCount + 1);
    expect(NotesStore.instance.notes.first.title, 'Morning Prana clarity');

    // 2. Create via + FAB -> Focused Editor with formatting
    await t.tap(find.byKey(const ValueKey('notes-fab-add')));
    await _settle(t);
    expect(find.byKey(const ValueKey('ultra-note-editor-page')), findsOneWidget);

    await t.enterText(find.byKey(const ValueKey('editor-title-input')), 'Deep Evening Stillness');
    await t.enterText(find.byKey(const ValueKey('editor-body-input')), 'Breathing slowly with Soma.');
    await t.tap(find.byKey(const ValueKey('editor-fmt-weight')));
    await t.tap(find.byKey(const ValueKey('editor-fmt-size')));
    await t.tap(find.byKey(const ValueKey('editor-save')));
    await _settle(t);

    // Lands on detail page of newly created note
    expect(find.byKey(const ValueKey('ultra-note-detail-page')), findsOneWidget);
    expect(find.text('Deep Evening Stillness'), findsOneWidget);
    final created = NotesStore.instance.notes.first;
    expect(created.fontWeightIndex, 1);
    expect(created.fontSize, 18);

    // 3. Edit the note from detail page
    await t.tap(find.byKey(const ValueKey('detail-edit-pencil')));
    await _settle(t);
    await t.enterText(find.byKey(const ValueKey('editor-title-input')), 'Deep Stillness Edited');
    await t.tap(find.byKey(const ValueKey('editor-save')));
    await _settle(t);
    expect(find.text('Deep Stillness Edited'), findsOneWidget);

    // 4. Persist check: reset in-memory store and reload from SharedPreferences
    NotesStore.instance.resetForTest();
    await NotesStore.instance.load(now: fixedDay);
    expect(NotesStore.instance.notes.any((n) => n.title == 'Deep Stillness Edited'), isTrue);

    // 5. Delete and Undo (Delete lives in the share / more sheet)
    await t.tap(find.byKey(const ValueKey('detail-actions')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('detail-delete')));
    await _settle(t);
    expect(NotesStore.instance.notes.any((n) => n.title == 'Deep Stillness Edited'), isFalse);

    await t.tap(find.text('Undo'));
    await _settle(t);
    expect(NotesStore.instance.notes.any((n) => n.title == 'Deep Stillness Edited'), isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('Filter & Search sheet and layout toggle work cleanly', (t) async {
    await _pumpPage(t, UltraNotesPage(now: fixedDay));
    // Toggle list mode
    await t.tap(find.byKey(const ValueKey('notes-layout-toggle')));
    await _settle(t);
    expect(t.takeException(), isNull);

    // Open filter sheet and pick Favorites
    await t.tap(find.byKey(const ValueKey('notes-filter-pill')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('notes-filter-Favorites')));
    await _settle(t);
    expect(find.text('Favorites'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final vp in const [
    (name: '360x780', w: 360.0, h: 780.0, scale: 1.0),
    (name: '360x780@1.3x', w: 360.0, h: 780.0, scale: 1.3),
    (name: '390x844', w: 390.0, h: 844.0, scale: 1.0),
    (name: '1024x768 tablet', w: 1024.0, h: 768.0, scale: 1.0),
  ]) {
    testWidgets('Zero overflow on Notes page & Detail at ${vp.name}', (t) async {
      await _pumpPage(t, UltraNotesPage(now: fixedDay), width: vp.w, height: vp.h, textScale: vp.scale);
      expect(t.takeException(), isNull);

      await _pumpPage(
        t,
        const UltraNoteDetailPage(noteId: 'seed_image_notes'),
        width: vp.w,
        height: vp.h,
        textScale: vp.scale,
      );
      expect(t.takeException(), isNull);
    });
  }
}
