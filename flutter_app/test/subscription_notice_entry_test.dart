import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/subscription.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() async {
    await Settings.instance.setTopPicksSkin(false);
  });

  for (final grove in [false, true]) {
    for (final agree in [true, false]) {
      final theme = grove ? 'grove' : 'classic';
      final action = agree ? 'agree' : 'not now';
      testWidgets('subscription screen $theme: $action', (t) async {
        await Settings.instance.setTopPicksSkin(grove);
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final nav = GlobalKey<NavigatorState>();
        await t.pumpWidget(MaterialApp(
          navigatorKey: nav,
          home: const Scaffold(body: Text('Home')),
        ));
        nav.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const SubscriptionScreen(),
        ));
        Future<void> settle() async {
          for (var i = 0; i < 12; i++) {
            await t.pump(const Duration(milliseconds: 100));
          }
        }

        await settle();
        expect(find.text('SUBSCRIBE'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('store-terms-next')));
        await settle();
        await t.tap(find.text(agree ? 'I Agree · Continue' : 'Not Now'));
        await settle();
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('nwsb_terms_subscription'), agree ? '1' : null);
        expect(find.byType(SubscriptionScreen),
            agree ? findsOneWidget : findsNothing);
        if (!agree) expect(find.text('Home'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
      });
    }
  }
}
