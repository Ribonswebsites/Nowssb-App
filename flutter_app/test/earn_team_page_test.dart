// NowssB Earn · Your team, built from Ribon's Instagram reference
// DhF43S7mAPi ("Split bill": Split with pill + Add people panel, total card,
// Equally / Amounts / Shares switch, Collected card with Remind).
// Shots: --dart-define=TEAM_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/features/earn/earn_start.dart';
import 'package:nowssb/features/earn/earn_team_page.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/programs/program_kit.dart' show ServerViewCache;
import 'package:nowssb/media/video_pool.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('TEAM_SHOTS', defaultValue: String.fromEnvironment('SHOTS'));
final _key = GlobalKey();
final _calls = <String, Map<String, dynamic>>{};

Map<String, dynamic> _summary({bool officer = true, bool empty = false}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return {
    'enabled': true,
    'words': officer ? 640 : 12,
    'standing': officer
        ? {'title': 'Executive Officer I', 'appoints': ['assistant', 'officer'], 'teamMax': 10, 'leg': [5, 1.5]}
        : {'title': 'Assistant Officer', 'appoints': <String>[], 'teamMax': 0, 'leg': [0, 0]},
    'ranks': [
      {'id': 'assistant', 'title': 'Assistant Officer', 'minWords': 0, 'appoints': <String>[]},
      {'id': 'officer', 'title': 'Officer', 'minWords': 100, 'appoints': ['assistant']},
      {'id': 'executive1', 'title': 'Executive Officer I', 'minWords': 500, 'appoints': ['assistant', 'officer']},
    ],
    'team': empty
        ? <Map<String, dynamic>>[]
        : [
            {'uid': 'a', 'name': 'Maria Lopez', 'rank': 'Officer', 'words': 220, 'level': 1, 'since': now - 86400000 * 9},
            {'uid': 'b', 'name': 'Daniel Ortiz', 'rank': 'Assistant Officer', 'words': 140, 'level': 1, 'since': now - 86400000 * 4},
            {'uid': 'c', 'name': 'Hannah West', 'rank': 'Assistant Officer', 'words': 60, 'level': 1, 'since': now - 86400000 * 2},
            {'uid': 'd', 'name': 'Jonah Kim', 'rank': 'Assistant Officer', 'words': 35, 'level': 2, 'since': now - 86400000},
          ],
    'invites': <Map<String, dynamic>>[],
    'sentInvites': empty
        ? <Map<String, dynamic>>[]
        : [
            {'id': 'x1', 'rank': 'officer', 'status': 'accepted', 'toName': 'Maria Lopez', 'at': now - 120000},
            {'id': 'x2', 'rank': 'assistant', 'status': 'accepted', 'toName': 'Daniel Ortiz', 'at': now - 18 * 60000},
            {'id': 'x3', 'rank': 'assistant', 'status': 'invited', 'toName': 'Priya Shah', 'at': now - 3600000},
          ],
  };
}

void _fake(Map<String, dynamic> s) {
  ServerViewCache.debugClear();
  _calls.clear();
  EconomyApi.debugHandler = (n, d) async {
    _calls[n] = d;
    if (n == 'earnSummary') return s;
    if (n == 'linkHub') return {'url': 'https://nowssb.com/w/app?r=SAAAU4938', 'code': 'SAAAU4938'};
    if (n == 'appoint') return {'invited': true, 'id': 'new'};
    return <String, dynamic>{};
  };
}

Future<void> _settle(WidgetTester t, [int n = 14]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _mount(WidgetTester t, Widget home, {double w = 390, double h = 1400, double scale = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // First mount only warms google_fonts (DM Sans); the real mount below
  // then lays out with real glyphs.
  await _app(t, home, scale);
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pump();
  }
  await letFontsLand(t);
  await t.pumpWidget(const SizedBox());
  await _app(t, home, scale);
  await precacheAll(t);
  await _settle(t, 6);
}

Future<void> _app(WidgetTester t, Widget home, double scale) async {
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: home,
  ));
  await _settle(t);
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  final prevShadows = debugDisableShadows;
  debugDisableShadows = false;
  try {
  await t.pump();
  await _settle(t, 4);
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  } finally {
    debugDisableShadows = prevShadows;
  }
}

List<String> _cut(WidgetTester t) {
  final out = <String>[];
  void visit(RenderObject r) {
    if (r is RenderParagraph && r.didExceedMaxLines) out.add(r.text.toPlainText());
    r.visitChildren(visit);
  }
  visit(t.binding.rootElement!.renderObject!);
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    await loadMaterialIcons();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    // Load every DM Sans weight the page uses before the first mount.
    for (final w in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) {
      GoogleFonts.dmSans(fontWeight: w);
    }
    await GoogleFonts.pendingFonts();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final m = EconomyMirror.instance;
    m.live = true;
    m.uid = 'seller';
    m.code = 'SAAAU4938';
  });
  tearDown(() {
    EconomyApi.debugHandler = null;
    debugShareHook = null;
  });

  testWidgets('leg 1: team card, total, switch, rows', (t) async {
    _fake(_summary());
    await _mount(t, const EarnTeamPage());
    expect(find.text('Your team'), findsOneWidget);
    expect(find.text('Team with you'), findsOneWidget);
    expect(find.text('4 people'), findsOneWidget);
    expect(find.text('Leg 1 pays you 5% · Leg 2 1.5%'), findsOneWidget);
    expect(find.text('Maria Lopez'), findsOneWidget);
    expect(find.text('Jonah Kim'), findsNothing); // Leg 2 only
    expect(find.text('You'), findsWidgets);
    await _shot(t, 'team_leg1');
    expect(_cut(t), isEmpty);
  });

  testWidgets('leg 2 tab', (t) async {
    _fake(_summary());
    await _mount(t, const EarnTeamPage());
    await t.tap(find.byKey(const ValueKey('earn-team-tab-1')));
    await _settle(t);
    expect(find.text('Jonah Kim'), findsOneWidget);
    expect(find.text('Maria Lopez'), findsNothing);
    await _shot(t, 'team_leg2');
  });

  testWidgets('add people panel: search, add by code, closes on outside tap', (t) async {
    _fake(_summary());
    await _mount(t, const EarnTeamPage());
    await t.tap(find.byKey(const ValueKey('earn-team-add')));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-add-panel')), findsOneWidget);
    expect(find.text('Add people'), findsOneWidget);
    expect(find.text('In team'), findsNWidgets(4));
    expect(find.byKey(const ValueKey('earn-add-remind-x3')), findsOneWidget);
    await _shot(t, 'team_add_people');
    await t.enterText(find.byKey(const ValueKey('earn-add-search')), 'rk77q');
    await _settle(t);
    expect(find.text('RK77Q'), findsOneWidget);
    expect(find.textContaining('As Assistant Officer'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('earn-add-rank-cycle')));
    await _settle(t);
    expect(find.textContaining('As Officer'), findsOneWidget);
    await _settle(t);
    await _shot(t, 'team_add_by_code');
    await t.tap(find.byKey(const ValueKey('earn-add-send')));
    await _settle(t, 20);
    expect(_calls['appoint'], {'code': 'RK77Q', 'rank': 'officer'});
    expect(find.byKey(const ValueKey('earn-add-panel')), findsNothing);
    expect(find.byKey(const ValueKey('earn-team-toast')), findsOneWidget);
    // Outside tap closes.
    await t.tap(find.byKey(const ValueKey('earn-team-add')));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-add-panel')), findsOneWidget);
    await t.tapAt(const Offset(195, 1300));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-add-panel')), findsNothing);
    await _settle(t, 35);
  });

  testWidgets('invites tab: joined card, remind → sent + banner', (t) async {
    _fake(_summary());
    String? shared;
    debugShareHook = (s) => shared = s;
    await _mount(t, const EarnTeamPage());
    await t.tap(find.byKey(const ValueKey('earn-team-tab-2')));
    await _settle(t);
    expect(find.text('2 of 3 joined'), findsOneWidget);
    expect(find.text('Waiting on Priya'), findsOneWidget);
    expect(find.text('Remind'), findsOneWidget);
    await _shot(t, 'team_invites');
    await t.tap(find.byKey(const ValueKey('earn-remind-x3')));
    await _settle(t, 6);
    expect(shared, contains('SAAAU4938'));
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Reminder ready for Priya'), findsOneWidget);
    await _shot(t, 'team_invites_reminded');
    // Undo on the banner puts the Remind pill back.
    await t.tap(find.byKey(const ValueKey('earn-team-toast-undo')));
    await _settle(t, 4);
    expect(find.text('Remind'), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-team-toast')), findsNothing);
    await _settle(t, 35);
  });

  testWidgets('more menu: frosted, closes on outside tap', (t) async {
    _fake(_summary());
    await _mount(t, const EarnTeamPage());
    await t.tap(find.byKey(const ValueKey('earn-team-more')));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-more-menu')), findsOneWidget);
    expect(find.text('Share my link'), findsOneWidget);
    await _shot(t, 'team_more_menu');
    await t.tapAt(const Offset(195, 1300));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-more-menu')), findsNothing);
    await t.tap(find.byKey(const ValueKey('earn-team-more')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('earn-more-add')));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-more-menu')), findsNothing);
    expect(find.byKey(const ValueKey('earn-add-panel')), findsOneWidget);
  });

  testWidgets('not yet able to add: note + share', (t) async {
    _fake(_summary(officer: false, empty: true));
    await _mount(t, const EarnTeamPage());
    expect(find.text('0 people'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('earn-team-add')));
    await _settle(t);
    expect(find.textContaining('From Officer (100 words sold)'), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-add-share')), findsOneWidget);
    await _shot(t, 'team_new_account_add');
  });

  for (final tab in [0, 1, 2]) {
    testWidgets('360 x1.3 tab $tab', (t) async {
      _fake(_summary());
      await _mount(t, const EarnTeamPage(), w: 360, h: 1700, scale: 1.3);
      await t.tap(find.byKey(ValueKey('earn-team-tab-$tab')));
      await _settle(t);
      await _shot(t, 'team_360_x1.3_tab$tab');
      expect(t.takeException(), isNull);
      expect(_cut(t), isEmpty);
    });
  }

  testWidgets('360 x1.3 add panel', (t) async {
    _fake(_summary());
    await _mount(t, const EarnTeamPage(), w: 360, h: 1700, scale: 1.3);
    await t.tap(find.byKey(const ValueKey('earn-team-add')));
    await _settle(t);
    await _shot(t, 'team_360_x1.3_add');
    expect(t.takeException(), isNull);
    expect(_cut(t), isEmpty);
  });

  testWidgets('Ultra Simple Earn: Team row opens the team page', (t) async {
    _fake(_summary());
    await _mount(t, Builder(builder: (c) => Scaffold(body: Center(child: TextButton(onPressed: () => EarnTeamPage.open(c, openAdd: true), child: const Text('Team'))))));
    await t.tap(find.text('Team'));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-team-page')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-add-panel')), findsOneWidget);
    // Back closes the panel first, then the page.
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-add-panel')), findsNothing);
    expect(find.byKey(const ValueKey('earn-team-page')), findsOneWidget);
  });
}
