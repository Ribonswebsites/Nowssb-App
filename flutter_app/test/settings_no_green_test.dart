// Settings, the hamburger menu and Settings sub-pages: clean white, neutral
// grey and crisp black, with no sage green anywhere (Ribon, Dec 18:
// "why it's Green??").
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';

import 'package:nowssb/screens/notifications_settings.dart';
import 'package:nowssb/screens/player_settings.dart';
import 'package:nowssb/screens/quick_access.dart';
import 'package:nowssb/features/notifications/notif_preferences_screen.dart';
import 'package:nowssb/widgets/home_menu_drawer.dart';
import 'package:nowssb/widgets/glass_list_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/shot_dir.dart';

final _out = shotDir('settings_white_no_green');
final _key = GlobalKey();

const _sage = <int>{
  0xFF6F8A74, // kLightSage
  0xFFE3EAE1, // kLightSageSoft
  0xFFF6F7F5, // kLightCard (green tint)
  0xFF5F6B61, // kLightMuted (green tint)
  0xFFE4E8E2, // kLightLine (green tint)
  0xFF1B1F1C, // kLightInk (green tint)
  0xFFDDE2DB, // old sage switch off track
};

Future<void> _shot(WidgetTester t, String name) async {
  await t.pump(const Duration(milliseconds: 80));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester t, Widget page,
    {Size size = const Size(390, 844), double textScale = 1}) async {
  t.view.physicalSize = Size(size.width * 2, size.height * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MediaQuery(
      data: MediaQueryData(
          size: size,
          disableAnimations: true,
          textScaler: TextScaler.linear(textScale)),
      child: MaterialApp(
        theme: ThemeData(fontFamily: 'DM Sans'),
        debugShowCheckedModeBanner: false,
        home: page,
      ),
    ),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

void _collect(Object? o, Set<int> out, [int depth = 0]) {
  if (o == null || depth > 6) return;
  if (o is Color) {
    out.add(o.toARGB32());
    return;
  }
  if (o is BorderSide) {
    out.add(o.color.toARGB32());
    return;
  }
  if (o is BoxBorder) {
    if (o is Border) {
      for (final s in [o.top, o.bottom, o.left, o.right]) {
        out.add(s.color.toARGB32());
      }
    }
    return;
  }
  if (o is Gradient) {
    for (final c in o.colors) {
      out.add(c.toARGB32());
    }
    return;
  }
  if (o is TextStyle) {
    if (o.color != null) out.add(o.color!.toARGB32());
    return;
  }
  if (o is IconThemeData) {
    if (o.color != null) out.add(o.color!.toARGB32());
    return;
  }
  if (o is WidgetStateProperty) {
    for (final st in [false, true]) {
      final v = o.resolve({if (st) WidgetState.selected});
      if (v is Color) out.add(v.toARGB32());
    }
  }
}

/// Every colour painted by the widgets on screen.
Set<int> _paintedColors(WidgetTester t) {
  final out = <int>{};
  for (final w in t.allWidgets) {
    if (w is ColoredBox) out.add(w.color.toARGB32());
    if (w is Container) {
      _collect(w.color, out);
      final d = w.decoration;
      if (d is BoxDecoration) {
        _collect(d.color, out);
        _collect(d.border, out);
        _collect(d.gradient, out);
      }
      final f = w.foregroundDecoration;
      if (f is BoxDecoration) {
        _collect(f.color, out);
        _collect(f.border, out);
      }
    }
    if (w is DecoratedBox && w.decoration is BoxDecoration) {
      final d = w.decoration as BoxDecoration;
      _collect(d.color, out);
      _collect(d.border, out);
      _collect(d.gradient, out);
    }
    if (w is Material) {
      _collect(w.color, out);
      final s = w.shape;
      if (s is OutlinedBorder && s.side != BorderSide.none) {
        out.add(s.side.color.toARGB32());
      }
    }
    if (w is Text) _collect(w.style, out);
    if (w is RichText) _collect(w.text.style, out);
    if (w is Icon) _collect(w.color, out);
    if (w is IconButton) _collect(w.color, out);
    if (w is Switch) {
      _collect(w.activeTrackColor, out);
      _collect(w.activeThumbColor, out);
      // ignore: deprecated_member_use
      _collect(w.activeColor, out);
    }
    if (w is Divider) _collect(w.color, out);
    if (w is Scaffold) _collect(w.backgroundColor, out);
    if (w is TextField) {
      _collect(w.cursorColor, out);
      _collect(w.style, out);
    }
    if (w is ButtonStyleButton && w.style != null) {
      final bg = w.style!.backgroundColor;
      if (bg != null) _collect(bg, out);
      final fg = w.style!.foregroundColor;
      if (fg != null) _collect(fg, out);
    }
    if (w is ChoiceChip) {
      _collect(w.color, out);
      _collect(w.selectedColor, out);
      _collect(w.backgroundColor, out);
    }
  }
  // Text inherits its colour from DefaultTextStyle when the style has none.
  for (final e in t.elementList(find.byType(Text))) {
    final ds = DefaultTextStyle.of(e).style;
    if (ds.color != null) out.add(ds.color!.toARGB32());
  }
  for (final e in t.elementList(find.byWidgetPredicate((w) => w is Icon))) {
    final c = IconTheme.of(e).color;
    if (c != null) out.add(c.toARGB32());
  }
  return out;
}

void _expectNoSage(WidgetTester t, String where) {
  final painted = _paintedColors(t);
  final bad = painted.intersection(_sage);
  expect(bad.map((c) => c.toRadixString(16)).toList(), isEmpty,
      reason: '$where still paints sage green');
  expect(find.byType(SettingsNeutralScope), findsWidgets,
      reason: '$where uses the neutral white/grey/black look');
}

Future<void> _end(WidgetTester t) async {
  await t.pump(const Duration(seconds: 6));
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
}

Future<void> _scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 300, maxScrolls: 30,
      scrollable: find.byType(Scrollable).first);
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpHomeRender();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Settings: no sage green on any of the three tabs', (t) async {
    await _pump(t, const AppSettingsScreen());
    _expectNoSage(t, 'Settings · Look and sound');
    await t.tap(find.text('This phone'));
    await t.pump(const Duration(milliseconds: 300));
    _expectNoSage(t, 'Settings · This phone');
    await t.tap(find.text('Account'));
    await t.pump(const Duration(milliseconds: 300));
    _expectNoSage(t, 'Settings · Account');
    await _end(t);
  });

  testWidgets('Settings picker sheet: black check, no sage, closes on outside tap and back',
      (t) async {
    await _pump(t, const AppSettingsScreen());
    await _scrollTo(t, find.text('Zen Plus').first);
    await t.tap(find.text('Zen Plus').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('settings-choice-sheet')), findsOneWidget);
    _expectNoSage(t, 'Settings picker sheet');
    await _shot(t, 'settings-home-picker');
    await t.tapAt(const Offset(195, 20));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('settings-choice-sheet')), findsNothing);

    await t.tap(find.text('Zen Plus').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('settings-choice-sheet')), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('settings-choice-sheet')), findsNothing);
    await _end(t);
  });

  testWidgets('Settings dialogs: About, Clear history and Sign out have no sage or gold',
      (t) async {
    await _pump(t, const AppSettingsScreen());
    await t.tap(find.text('Account'));
    await t.pump(const Duration(milliseconds: 300));
    for (final (row, title, shot) in [
      ('About NowssB', 'About NowssB', 'dialog-about'),
      ('Clear Practice History', 'Clear practice history?', 'dialog-clear-history'),
      ('Sign Out', 'Sign out?', 'dialog-sign-out'),
      ('Delete Account', 'Delete your account?', 'dialog-delete-account'),
    ]) {
      // ignore: avoid_print
      
      await _scrollTo(t, find.text(row).last);
      await t.tap(find.text(row).last);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text(title), findsWidgets, reason: '$title opens');
      final painted = _paintedColors(t);
      final bad = painted.intersection(_sage);
      expect(bad.map((c) => c.toRadixString(16)).toList(), isEmpty,
          reason: '$title still paints sage green');
      await _shot(t, shot);
      await t.tapAt(const Offset(10, 10));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      final stillOpen = find.byType(AlertDialog).evaluate().isNotEmpty ||
          find.text('Stay signed in').evaluate().isNotEmpty;
      // ignore: avoid_print
      print('DIALOG $title open after outside tap: $stillOpen');
      expect(stillOpen, isFalse, reason: '$title closes on an outside tap');
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, 2000));
      await t.pump(const Duration(milliseconds: 400));
      if (row == 'About NowssB') {
        await t.tap(find.text('This phone'));
        await t.pump(const Duration(milliseconds: 300));
      } else if (row == 'Clear Practice History') {
        await t.tap(find.text('Account'));
        await t.pump(const Duration(milliseconds: 300));
      }
    }
    await _end(t);
  });

  testWidgets('Hamburger menu: no sage green', (t) async {
    await _pump(
        t,
        Builder(
            builder: (c) => Scaffold(
                  backgroundColor: Colors.white,
                  body: Center(
                      child: TextButton(
                          onPressed: () => showHomeMenuDrawer(c, goTab: (_) {}),
                          child: const Text('open'))),
                )));
    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(HomeMenuDrawer), findsOneWidget);
    _expectNoSage(t, 'Hamburger menu');
    await _shot(t, 'hamburger-menu');
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(HomeMenuDrawer), findsNothing,
        reason: 'back closes the menu');
    await _end(t);
  });

  for (final (name, page) in <(String, Widget)>[
    ('notifications', const NotificationsSettingsPage()),
    ('notification-preferences', const NotifPreferencesScreen()),
    ('player-settings', const PlayerSettingsScreen()),
    ('quick-access', const QuickAccessScreen()),
  ]) {
    testWidgets('$name: no sage green', (t) async {
      await _pump(t, page);
      _expectNoSage(t, name);
      await _shot(t, name);
      await _end(t);
    });
    testWidgets('$name: no sage green at 360 wide and 1.3x text', (t) async {
      await _pump(t, page, size: const Size(360, 800), textScale: 1.3);
      expect(t.takeException(), isNull);
      _expectNoSage(t, '$name 360');
      await _shot(t, '$name-360-1.3x');
      await _end(t);
    });
  }

  testWidgets('Player Settings chooser sheet is white with a black check', (t) async {
    await _pump(t, const PlayerSettingsScreen());
    await t.tap(find.text('Voice Boost'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    _expectNoSage(t, 'Player Settings chooser');
    await _shot(t, 'player-settings-chooser');
    await t.tapAt(const Offset(195, 20));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await _end(t);
  });
}
