// Ribon's tablet fixes (Nov 25): the client's 11" Android tablet in
// portrait (800x1280 logical, nav rail) and landscape (1280x800, sidebar),
// plus the sizes he asked to be checked (1600x2560, 2560x1600) and a phone
// (412x915) that must keep its own layout.
//
//   * Normal home is the full home on a tablet (not one banner and a void).
//   * Pages keep a readable centre column; the player is a full dashboard.
//   * Login: tablet only — the film covers the left half in landscape
//     and the top in portrait (cover, on the subject, no phone card);
//     the form fills the rest. Phone login is unchanged.
//   * Earn data is kept in memory: a revisit draws at once, no refetch.
//   * Admin accounts never get a coin pop-up; no in-app notification row.
//
// Screenshots: --dart-define=TABLET_FIX_SHOTS=<dir>.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/admin/admin_mode.dart';
import 'package:nowssb/admin/admin_state.dart';
import 'package:nowssb/admin/edit_fab.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/live_cache.dart';
import 'package:nowssb/data/notifications.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/coins/coins_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/economy/reward_overlay.dart';
import 'package:nowssb/features/programs/program_kit.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/quotes_live.dart';
import 'package:nowssb/screens/splash.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/shell/tablet_frame.dart';
import 'package:nowssb/theme/theme.dart';
import 'package:nowssb/widgets/faint_film.dart';
import 'package:nowssb/widgets/login_stage.dart';
import 'package:nowssb/widgets/notification_popup.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';
import 'support/client_words_fixture.dart' show allRecordingsBundled;

const _out = String.fromEnvironment('TABLET_FIX_SHOTS');
// 2 renders the 800x1280 tablet as the device draws it (1600x2560 pixels).
const _ratio = int.fromEnvironment('TABLET_FIX_SHOT_RATIO', defaultValue: 1);
final _shotKey = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _precache(WidgetTester t) async {
  final imgs = [
    for (final e in find.byType(Image).evaluate()) (e, (e.widget as Image).image),
  ];
  await t.runAsync(() async {
    final jobs = <Future<void>>[];
    for (final (e, p) in imgs) {
      if (p is NetworkImage) continue;
      jobs.add(precacheImage(p, e).catchError((_) {}));
    }
    try {
      await Future.wait(jobs).timeout(const Duration(seconds: 4));
    } catch (_) {}
  });
  await t.pump(const Duration(milliseconds: 100));
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await _precache(t);
  // Late font loads land first; a load started in the test's fake clock
  // never finishes in real time, so do not wait on it for ever.
  await t.runAsync(() => GoogleFonts.pendingFonts().timeout(const Duration(seconds: 3), onTimeout: () => const []));
  await t.pump(const Duration(milliseconds: 50));
  await _precache(t);
  final ro = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: _ratio.toDouble());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Layout errors (overflow and the like) raised while [body] runs. Network
/// pictures that cannot load in a test are not layout errors.
Future<List<String>> _errorsDuring(Future<void> Function() body) async {
  final errs = <String>[];
  final prev = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.exception is TestFailure) { prev?.call(d); return; }
    final s = d.exceptionAsString().split('\n').first;
    if (s.contains('HttpException') || s.contains('NetworkImage') || s.contains('Unable to load asset')) return;
    errs.add(s);
  };
  addTearDown(() => FlutterError.onError = prev);
  try {
    await body();
  } finally {
    FlutterError.onError = prev;
  }
  return errs;
}

Future<GlobalKey<NavigatorState>> _app(WidgetTester t, Size s, {bool adminFab = false}) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final nav = GlobalKey<NavigatorState>();
  SplashGate.done.value = true;
  await t.pumpWidget(MaterialApp(
      navigatorKey: nav,
      navigatorObservers: [TabletShellGate.observer],
      theme: NwsbTheme.light,
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
          key: _shotKey,
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: Colors.black)),
            const Positioned.fill(child: FaintFilm()),
            if (adminFab)
              Positioned.fill(child: AdminEditFab(navigatorKey: nav, child: TabletFrame(navigatorKey: nav, child: child ?? const SizedBox())))
            else
              TabletFrame(navigatorKey: nav, child: child ?? const SizedBox()),
          ])),
      home: const NavShell()));
  await _settle(t, 15);
  final termsNext = find.byKey(const ValueKey('store-terms-next'));
  if (termsNext.evaluate().isNotEmpty) {
    await t.tap(termsNext.first);
    await _settle(t, 8);
  }
  final agree = find.text('I Agree · Continue');
  if (agree.evaluate().isNotEmpty) {
    await t.tap(agree.first, warnIfMissed: false);
    await _settle(t, 12);
  }
  for (var i = 0; i < 3 && nav.currentState!.canPop(); i++) {
    nav.currentState!.pop();
    await _settle(t, 4);
  }
  return nav;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 5));
}

const _coinsSample = <String, dynamic>{
  'wallet': {'coins': 1240},
  'today': {
    'freeCoins': 40, 'ceiling': 250, 'ceilingNow': 250,
    'actions': [
      {'id': 'open', 'title': 'Open the app', 'coins': 5, 'per': 'day', 'limit': 1, 'done': 1, 'free': true},
      {'id': 'ring_listen', 'title': 'Practice Ring · listen', 'coins': 5, 'per': 'day', 'limit': 1, 'done': 0, 'free': true},
    ],
  },
  'recentCoins': [
    {'delta': 5, 'label': 'Daily check-in', 'at': 1764547200000},
    {'delta': -40, 'label': 'Unlocked a word', 'at': 1764460800000},
  ],
};

const _sizes = {
  'tablet-portrait': Size(800, 1280),
  'tablet-landscape': Size(1280, 800),
  'big-portrait': Size(1600, 2560),
  'big-landscape': Size(2560, 1600),
  'phone': Size(412, 915),
};

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1', 'nowssb_name': 'Ribon'});
  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    await loadRoboto();
    await loadMaterialIcons();
    await loadDmSans();
    await loadAnton();
    await loadTestFont('SF Pro Display', ['test/fonts/DMSans.ttf']);
    await loadTestFont('CormorantGaramond', ['assets/fonts/CormorantGaramond-Variable.ttf']);
    // Load every google_fonts face the pages use now, in real time, so text
    // in the renders is real text (a load first asked for inside a test's
    // fake clock never lands and the render falls back to square glyphs).
    for (final w in FontWeight.values) {
      for (final st in FontStyle.values) {
        GoogleFonts.dmSans(fontWeight: w, fontStyle: st);
        GoogleFonts.outfit(fontWeight: w, fontStyle: st);
        GoogleFonts.oswald(fontWeight: w, fontStyle: st);
        GoogleFonts.libreBaskerville(fontWeight: w, fontStyle: st);
        GoogleFonts.anton(fontWeight: w, fontStyle: st);
      }
    }
    try {
      await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 20));
    } catch (_) {}
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await ContentStore.instance.start();
    ContentStore.recordedWordsOnly = true;
    ContentStore.instance.debugRecompute();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/url_launcher'), (c) async => true);
  });

  // Loads every font the pages use once, so the first real shot does not
  // catch them half-loaded.
  testWidgets('warm up', (t) async {
    await _errorsDuring(() async {
      await _app(t, const Size(800, 1280));
      await _settle(t, 10);
    });
    await _end(t);
  });

  for (final e in _sizes.entries) {
    final tag = e.key;
    final size = e.value;
    final phone = size.shortestSide < 600;
    final landscape = size.width > size.height;

    testWidgets('$tag: homes, Store and Earn lay out in a sensible column', (t) async {
      late GlobalKey<NavigatorState> nav;
      final errs = await _errorsDuring(() async {
        nav = await _app(t, size);
        for (final zen in [false, true]) {
          await Settings.instance.setFashionHome(zen);
          NavScope.goTo(nav.currentState!.overlay!.context, 0);
          await _settle(t, 10);
          if (!zen) expect(find.byType(HomeNormal), findsOneWidget);
          await _shot(t, '$tag/${zen ? 'zen' : 'normal'}-home');
        }
        await Settings.instance.setFashionHome(false);
        for (final tab in const {'practice': 1, 'store': 3, 'library': 2, 'profile': 4}.entries) {
          NavScope.goTo(nav.currentState!.overlay!.context, tab.value);
          await _settle(t, 10);
          if (!phone) {
            final w = t.getSize(find.byKey(const ValueKey('tablet-centre'))).width;
            expect(w, greaterThan(size.width * 0.5), reason: '${tab.key} fills the panel');
          }
          await _shot(t, '$tag/${tab.key}');
        }
        nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const EarnTabsPage(initialTab: 'overview')));
        await _settle(t, 16);
        if (!phone) {
          expect(t.getSize(find.byKey(const ValueKey('tablet-centre'))).width, greaterThan(size.width * 0.5));
        }
        await _shot(t, '$tag/earn-overview');
        nav.currentState!.pop();
        await _settle(t, 6);
        // The Earn home, Coins and Settings pages (each over the shell).
        for (final p in <String, Widget>{
          'earn': const CircleScreen(),
          'coins': const CoinsScreen(),
          // The wallet as a signed-in person sees it (sample numbers).
          'coins-wallet': Scaffold(backgroundColor: Colors.black, body: SafeArea(child: CoinsBody(summary: _coinsSample))),
          'settings': const AppSettingsScreen(),
        }.entries) {
          nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => p.value));
          await _settle(t, 16);
          for (var i = 0; i < 3; i++) {
            // First-visit intro cards (once per person) are not the page.
            if (nav.currentState!.canPop() && find.byType(p.value.runtimeType).evaluate().isNotEmpty && ModalRoute.of(t.element(find.byType(p.value.runtimeType)))?.isCurrent == false) {
              nav.currentState!.pop();
              await _settle(t, 6);
            }
          }
          if (!phone) {
            expect(t.getSize(find.byKey(const ValueKey('tablet-centre'))).width, greaterThan(size.width * 0.5), reason: '${p.key} fills the panel');
          }
          await _shot(t, '$tag/${p.key}');
          nav.currentState!.pop();
          await _settle(t, 6);
        }
      });
      expect(errs.where((s) => s.contains('overflowed')), isEmpty);
      await _end(t);
    });

    testWidgets('$tag: player', (t) async {
      final errs = await _errorsDuring(() async {
        final nav = await _app(t, size);
        nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => PracticePlayerScreen(words: ContentStore.instance.library.take(6).toList(), title: 'Morning Ritual', showIntro: false)));
        await _settle(t, 18);
        if (phone) {
          expect(find.byKey(const ValueKey('player-tablet-landscape')), findsNothing);
          expect(find.byKey(const ValueKey('player-tablet-portrait')), findsNothing);
        } else {
          expect(find.byKey(ValueKey(landscape ? 'player-tablet-landscape' : 'player-tablet-portrait')), findsOneWidget);
          expect(find.byKey(const ValueKey('player-tablet-queue')), findsOneWidget);
          // The dashboard uses the panel's whole width (no reading cap).
          final w = t.getSize(find.byKey(const ValueKey('tablet-centre'))).width;
          expect(w, greaterThan(TabletBp.page - 40));
          // One queue: the full list, never the small Up Next card as well.
          expect(find.text('UP NEXT'), findsNothing);
          expect(find.text('Up next'), findsOneWidget);
          expect(find.byKey(const ValueKey('tablet-queue-sound-library')), findsOneWidget);
          expect(find.byKey(const ValueKey('tablet-queue-open-sheet')), findsOneWidget);
          // The queue is on screen with room for rows (not pushed off it).
          final q = t.getRect(find.byKey(const ValueKey('player-tablet-queue')));
          expect(q.top, lessThan(size.height - 200), reason: 'queue starts on screen');
          expect(q.bottom, lessThanOrEqualTo(size.height + 0.5));
          // No dead space under the queue.
          expect(size.height - q.bottom, lessThan(40));
        }
        await _shot(t, '$tag/player');
        if (!phone) {
          // Tap a row to play it (the queue's own function is kept).
          final rows = find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('tablet-queue-') && '${(w.key as ValueKey).value}'.endsWith('-1'));
          expect(rows, findsOneWidget);
          await t.tap(rows, warnIfMissed: false);
          await _settle(t, 6);
          expect(find.textContaining(RegExp('ram', caseSensitive: false)), findsWidgets);
        }
      });
      expect(errs.where((s) => s.contains('overflowed')), isEmpty);
      await _end(t);
    }, skip: !allRecordingsBundled);

    testWidgets('$tag: login', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final id = TextEditingController();
      final secret = TextEditingController();
      Widget login() => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: NwsbTheme.light,
            home: RepaintBoundary(
              key: _shotKey,
              child: Scaffold(
                backgroundColor: Colors.black,
                body: LoginStage(
                  id: id,
                  secret: secret,
                  busy: false,
                  obscure: true,
                  remember: true,
                  createAccount: false,
                  codeSent: false,
                  onSubmit: () {},
                  onGoogle: () {},
                  onApple: () {},
                  onForgot: () {},
                  onToggleCreate: () {},
                  onToggleObscure: () {},
                  onToggleRemember: () {},
                  onExplore: () {},
                ),
              ),
            ),
          );
      // Fonts load on first use: draw once, let them land, then measure.
      await _errorsDuring(() async {
        await t.pumpWidget(login());
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
        await t.pumpWidget(const SizedBox());
      });
      final errs = await _errorsDuring(() async {
        await t.pumpWidget(login());
        await _settle(t, 8);
        if (phone) {
          expect(find.byKey(const ValueKey('login-tablet')), findsNothing);
          expect(find.byKey(const ValueKey('login-tablet-film')), findsNothing);
          expect(find.byKey(const ValueKey('login-tablet-mosaic')), findsNothing);
        } else {
          expect(find.byKey(const ValueKey('login-tablet')), findsOneWidget);
          expect(find.byKey(const ValueKey('login-tablet-mosaic')), findsNothing);
          final film = t.getRect(find.byKey(const ValueKey('login-tablet-film')));
          final form = t.getRect(find.byKey(const ValueKey('login-tablet-form')));
          expect(find.text('Log In'), findsOneWidget);
          expect(find.text('Continue with Google'), findsOneWidget);
          expect(find.text('Continue with Apple'), findsOneWidget);
          expect(find.text('Explore without account'), findsOneWidget);
          expect(form.bottom, lessThanOrEqualTo(size.height + 0.5));
          expect(form.right, lessThanOrEqualTo(size.width + 0.5));
          final landscape = size.width > size.height;
          if (landscape) {
            // Film fills the left half, edge to edge; form fills the right.
            expect(film.left, closeTo(0, 0.5));
            expect(film.top, closeTo(0, 0.5));
            expect(film.bottom, closeTo(size.height, 0.5));
            expect(film.width, closeTo(size.width / 2, 0.5));
            expect(form.left, closeTo(size.width / 2, 0.5));
            expect(form.top, closeTo(0, 0.5));
            expect(form.bottom, closeTo(size.height, 0.5));
            expect(form.right, closeTo(size.width, 0.5));
          } else {
            // Film fills the top, full width; form sits under it to the bottom.
            expect(film.left, closeTo(0, 0.5));
            expect(film.top, closeTo(0, 0.5));
            expect(film.width, closeTo(size.width, 0.5));
            expect(form.left, closeTo(0, 0.5));
            expect(form.right, closeTo(size.width, 0.5));
            expect(form.top, closeTo(film.bottom, 0.5));
            expect(form.bottom, closeTo(size.height, 0.5));
            expect(film.bottom, greaterThan(size.height * 0.30));
          }
        }
        await _shot(t, '$tag/login');
      });
      // The phone login is the unchanged phone layout (its fit depends on
      // the fonts the test has); the tablet layout must always fit.
      if (!phone) expect(errs.where((s) => s.contains('overflowed')), isEmpty);
      await t.pumpWidget(const SizedBox());
      id.dispose();
      secret.dispose();
    });
  }

  for (final size in const [Size(1600, 2560), Size(2560, 1600), Size(412, 915)]) {
    testWidgets('splash ${size.width.toInt()}x${size.height.toInt()}: the film at its own shape on a tablet', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: Splash(onDone: () {})));
      await t.pump(const Duration(milliseconds: 100));
      final tablet = size.shortestSide >= 600;
      expect(find.byKey(const ValueKey('splash-tablet')), tablet ? findsOneWidget : findsNothing);
      if (tablet) {
        final r = t.getRect(find.descendant(of: find.byKey(const ValueKey('splash-tablet')), matching: find.byType(AspectRatio)).first);
        // Contained at the clip's own shape (never zoomed to cover).
        expect(r.width, lessThanOrEqualTo(size.width + 0.5));
        expect(r.height, lessThanOrEqualTo(size.height + 0.5));
        expect(r.width >= size.width - 0.5 || r.height >= size.height - 0.5, isTrue);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }

  for (final size in const [Size(1600, 2560), Size(2560, 1600), Size(800, 1280), Size(1280, 800)]) {
    testWidgets('admin player ${size.width.toInt()}x${size.height.toInt()}: Admin pill and Edit pencil stay off the queue', (t) async {
      AdminState.instance.debugSetAdmin(true);
      await t.runAsync(() => AdminMode.instance.set(AppSide.member)); // the member app, as an admin sees it
      addTearDown(() => AdminState.instance.debugSetAdmin(false));
      final errs = await _errorsDuring(() async {
        final nav = await _app(t, size, adminFab: true);
        nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => PracticePlayerScreen(words: ContentStore.instance.library.take(6).toList(), title: 'Morning Ritual', showIntro: false)));
        await _settle(t, 18);
        final pencil = t.getRect(find.byWidgetPredicate((w) => w is Tooltip && (w.message ?? '').startsWith('Edit layout')).last);
        final pill = t.getRect(find.text('Admin').last);
        final queue = t.getRect(find.byKey(const ValueKey('player-tablet-queue')));
        expect(pencil.overlaps(queue), isFalse, reason: 'pencil $pencil vs queue $queue');
        expect(pill.overlaps(queue), isFalse, reason: 'pill $pill vs queue $queue');
        await _shot(t, 'admin-${size.width.toInt()}x${size.height.toInt()}/player');
      });
      expect(errs.where((s) => s.contains('overflowed')), isEmpty);
      AdminState.instance.debugSetAdmin(false);
      await _end(t);
    }, skip: !allRecordingsBundled);
  }

  testWidgets('tablet portrait to landscape keeps the page and its state', (t) async {
    final errs = await _errorsDuring(() async {
      final nav = await _app(t, const Size(800, 1280));
      NavScope.goTo(nav.currentState!.overlay!.context, 3);
      await _settle(t, 8);
      final shell = t.state(find.byType(NavShell));
      t.view.physicalSize = const Size(1280, 800);
      await _settle(t, 8);
      expect(t.state(find.byType(NavShell)), same(shell));
      expect(TabletShellGate.tab.value, 3);
      expect(find.byType(TabletSidebar), findsOneWidget);
    });
    expect(errs.where((s) => s.contains('overflowed')), isEmpty);
    await _end(t);
  });

  group('Earn stays loaded', () {
    tearDown(() {
      EconomyApi.debugHandler = null;
      ServerViewCache.debugClear();
    });

    testWidgets('a revisit draws from memory and does not refetch', (t) async {
      var calls = 0;
      EconomyApi.debugHandler = (name, data) async {
        calls++;
        return {'value': 'answer $calls'};
      };
      Widget page() => MaterialApp(
            home: Scaffold(
              body: ServerView(
                action: 'earnSummary',
                builder: (c, r, _) => Text('${r['value']}', textDirection: TextDirection.ltr),
              ),
            ),
          );
      await t.pumpWidget(page());
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('answer 1'), findsOneWidget);
      expect(calls, 1);
      // Leave and come back (another page, then back).
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(page());
      // First frame of the revisit: the answer, no loader, no new request.
      expect(find.text('answer 1'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(calls, 1);
    });

    test('a live query is opened once and replays its last value', () async {
      var opened = 0;
      Stream<int> open() {
        opened++;
        // A live query (Firestore snapshots) stays open.
        final c = StreamController<int>();
        c.add(7);
        return c.stream;
      }

      final a = await LiveCache.of('t:x', open).first;
      final b = await LiveCache.of('t:x', open).first;
      expect(a, 7);
      expect(b, 7);
      expect(opened, 1);
      expect(LiveCache.latest<int>('t:x'), 7);
    });

    test('a live query that failed is reopened by the next visit', () async {
      var opened = 0;
      Stream<int> open() {
        opened++;
        if (opened == 1) return Stream<int>.error(StateError('offline'));
        final c = StreamController<int>();
        c.add(9);
        return c.stream;
      }

      Object? err;
      try {
        await LiveCache.of('t:err', open).first;
      } catch (e) {
        err = e;
      }
      expect(err, isA<StateError>());
      // The page opens again: a fresh query, a real value, not the old error.
      final v = await LiveCache.of('t:err', open).first;
      expect(v, 9);
      expect(opened, 2);
      // And from then on it is shared again.
      expect(await LiveCache.of('t:err', open).first, 9);
      expect(opened, 2);
    });
  });

  group('pop-ups', () {
    tearDown(() {
      AdminState.instance.debugSetAdmin(false);
      RewardOverlay.debugPlayInTests = false;
      RewardOverlay.debugReset();
    });

    testWidgets('an admin account never gets a coin pop-up', (t) async {
      RewardOverlay.debugPlayInTests = true;
      RewardOverlay.debugReset();
      await t.pumpWidget(MaterialApp(navigatorKey: RewardOverlay.navigatorKey, home: const Scaffold()));
      AdminState.instance.debugSetAdmin(true);
      await RewardOverlay.coins(25, from: 0, to: 25);
      await RewardOverlay.reveal(title: 'You won', items: const [
        {'type': 'coins', 'coins': 25, 'label': '25 coins'},
      ]);
      await t.pump(const Duration(milliseconds: 300));
      expect(RewardOverlay.navigatorKey.currentState!.canPop(), isFalse);
      expect(find.textContaining('25'), findsNothing);

      // A member still gets it (the gate is the admin account, nothing else).
      AdminState.instance.debugSetAdmin(false);
      RewardOverlay.reveal(title: 'You won', items: const [
        {'type': 'coins', 'coins': 25, 'label': '25 coins'},
      ]);
      await t.pump(const Duration(milliseconds: 50));
      await t.pump(const Duration(milliseconds: 500));
      expect(RewardOverlay.navigatorKey.currentState!.canPop(), isTrue);
      RewardOverlay.navigatorKey.currentState!.pop();
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('no in-app notification pop-up row, ever', (t) async {
      SplashGate.done.value = true;
      DailyQuoteGate.done.value = true;
      await NotifStore.instance.load();
      await t.pumpWidget(const MaterialApp(home: NotificationPopupHost(child: Scaffold(body: Text('page')))));
      await NotifStore.instance.notify(type: 'offers', title: 'Big offer', body: 'Today only');
      await t.pump(const Duration(milliseconds: 300));
      expect(NotifStore.instance.feed.where((e) => e.title == 'Big offer'), isNotEmpty);
      expect(find.byKey(const ValueKey('nwsb-notif-row')), findsNothing);
      expect(find.text('Big offer'), findsNothing);
      expect(find.text('page'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 7));
    });
  });
}
