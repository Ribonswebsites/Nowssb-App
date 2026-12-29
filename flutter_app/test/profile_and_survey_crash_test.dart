// Regression: Profile name editor and the player's experience survey used to
// end on the red '_dependents.isEmpty' screen.
//
// Profile: the Edit name dialog disposed its TextEditingController as soon as
// showDialog returned, while the route was still animating out.
// Survey: option fade used Curves.easeOutBack as Opacity, which overshoots 1.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/theme/fashion_trending.dart';
import 'package:nowssb/widgets/pronunciation_survey.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

Future<void> _pump(WidgetTester t, Widget home) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    builder: (c, child) => FashionTrendingHost(
      child: NormalStoreHost(child: child ?? const SizedBox()),
    ),
    home: home,
  ));
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _close(WidgetTester t) async {
  await letFontsLand(t);
  await t.pumpWidget(const SizedBox());
  await t.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_hub': '1',
      'nowssb_name': 'Practitioner',
    });
    await Settings.instance.load();
  });

  testWidgets('Grove Profile tab opens with a saved name, photo, and keyboard inset', (t) async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_hub': '1',
      'nwsb_top_picks_skin': true,
      'nowssb_name': 'Asha Rahman',
      'nwsb_photo_path': 'assets/avatars/figurine_glasses.webp',
      'nowssb_reminder': '07:30',
    });
    await Settings.instance.load();
    await Settings.instance.setTopPicksSkin(true);
    await _pump(t, const NavShell());
    t.view.viewInsets = const FakeViewPadding(bottom: 280);
    await t.pump();
    await t.tap(find.text('Profile').last);
    for (var i = 0; i < 16; i++) {
      await t.pump(const Duration(milliseconds: 50));
      expect(t.takeException(), isNull);
    }
    expect(find.text('Asha Rahman'), findsWidgets);
    t.view.resetViewInsets();
    await _close(t);
  });

  for (final sculpt in [false, true]) {
    final theme = sculpt ? 'Sculpt' : 'Classic';

    testWidgets('Profile tab opens in $theme', (t) async {
      await Settings.instance.setTopPicksSkin(sculpt);
      await _pump(t, const NavShell());
      await t.tap(find.text('Profile').last);
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 80));
      }
      expect(t.takeException(), isNull);
      expect(find.text('Profile'), findsWidgets);
      await _close(t);
    });

    testWidgets('Profile name editor closes cleanly in $theme', (t) async {
      await Settings.instance.setTopPicksSkin(sculpt);
      await _pump(t, const ProfileScreen());
      expect(t.takeException(), isNull);

      await t.tap(find.text('Practitioner').first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Edit name'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      await t.tap(find.text('Cancel'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
      expect(find.text('Edit name'), findsNothing);

      await t.tap(find.text('Practitioner').first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      await t.enterText(find.byType(TextField), 'Ribon');
      await t.tap(find.text('Save'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
      expect(find.text('Ribon'), findsWidgets);
      await t.pump(const Duration(milliseconds: 1900));
      await _close(t);
    });
  }

  testWidgets('player experience survey opens, answers, and closes', (t) async {
    SharedPreferences.setMockInitialValues({});
    await _pump(
      t,
      Builder(builder: (context) {
        return Scaffold(
          body: TextButton(
            onPressed: () => showPronunciationSurveyIfNeeded(context),
            child: const Text('Open survey'),
          ),
        );
      }),
    );

    await t.tap(find.text('Open survey'));
    await t.pump();
    // Drive the easeOutBack option animations through the overshoot.
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 40));
      expect(t.takeException(), isNull);
    }

    expect(find.textContaining('experience'), findsOneWidget);
    await t.tap(find.textContaining('experience'));
    await t.pump(const Duration(milliseconds: 250));
    expect(t.takeException(), isNull);

    await t.tap(find.byTooltip('Close feedback'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    expect(find.textContaining('experience'), findsNothing);
    await _close(t);
  });
}
