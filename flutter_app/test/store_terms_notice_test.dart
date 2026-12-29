import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/intro_guide.dart';
import 'package:nowssb/screens/store/store_terms_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _shot = ValueKey('store-terms-shot');

Future<void> _fonts() async {
  final loader = FontLoader('Inter');
  for (final name in [
    'Inter-ExtraLight.ttf',
    'Inter-Light.ttf',
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
  ]) {
    final f = File('assets/fonts/$name');
    loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await loader.load();
}

Future<GlobalKey<NavigatorState>> _open(
  WidgetTester t, {
  String which = 'subscription',
  String head = 'Before you subscribe',
  Size size = const Size(390, 844),
  double textScale = 1,
  bool host = false,
}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final nav = GlobalKey<NavigatorState>();
  await t.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: nav,
        theme: ThemeData(fontFamily: 'Inter'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: const Scaffold(body: Text('Home')),
      ),
    ),
  );
  const store = Scaffold(body: Center(child: Text('Store content')));
  nav.currentState!.push(
    MaterialPageRoute<void>(
      builder: (context) => host
          ? StoreTermsHost(which: which, head: head, child: store)
          : _Launcher(which: which, head: head, child: store),
    ),
  );
  await t.pumpAndSettle();
  return nav;
}

class _Launcher extends StatefulWidget {
  const _Launcher({
    required this.which,
    required this.head,
    required this.child,
  });
  final String which;
  final String head;
  final Widget child;

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        askStoreTerms(context, which: widget.which, head: widget.head);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<void> _next(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('store-terms-next')));
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_fonts);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.setTopPicksSkin(false);
  });
  tearDown(() async {
    await Settings.instance.setTopPicksSkin(false);
  });

  for (final grove in [false, true]) {
    final theme = grove ? 'grove' : 'classic';

    testWidgets('$theme: agreement saves consent for this store only',
        (t) async {
      await Settings.instance.setTopPicksSkin(grove);
      final nav = await _open(t);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(find.text('SUBSCRIBE'), findsOneWidget);
      expect(find.text('I Agree · Continue'), findsNothing);
      expect(find.byType(BackdropFilter), findsWidgets);
      if (grove) {
        expect(find.byKey(const ValueKey('store-terms-orb')), findsNothing);
        expect(find.byKey(const ValueKey('store-terms-grove-plants')),
            findsOneWidget);
      } else {
        expect(find.byKey(const ValueKey('store-terms-orb')), findsOneWidget);
        expect(find.byKey(const ValueKey('store-terms-grove-plants')),
            findsNothing);
        final orbImages = t.widgetList<Image>(find.descendant(
          of: find.byKey(const ValueKey('store-terms-orb')),
          matching: find.byType(Image),
        ));
        expect(
          orbImages.any((image) =>
              image.image is AssetImage &&
              (image.image as AssetImage).assetName ==
                  'assets/subscribe_notice/classic_step1_hero.webp'),
          isTrue,
        );
        expect(
          orbImages.any((image) =>
              image.image is AssetImage &&
              ((image.image as AssetImage).assetName.contains('notice_orb') ||
                  (image.image as AssetImage)
                      .assetName
                      .contains('sotto_listening'))),
          isFalse,
        );
      }

      expect(find.text('Read it'), findsOneWidget);
      expect(find.textContaining('Natural-Origin Word Science'), findsNothing);
      await t.tap(find.byKey(const ValueKey('store-terms-read-0')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('store-terms-read-page')), findsOneWidget);
      expect(find.textContaining('Natural-Origin Word Science'), findsOneWidget);
      expect(
        find.text('This store describes words and their meanings by their sounds.'),
        findsOneWidget,
      );
      expect(find.text('I Agree · Continue'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('store-terms-read-back')));
      await t.pumpAndSettle();
      expect(find.text('1 of 2'), findsOneWidget);

      await _next(t);
      expect(find.text('2 of 2'), findsOneWidget);
      expect(find.text('Read it'), findsOneWidget);
      expect(find.textContaining('hypothesis offered for testing'), findsNothing);
      await t.tap(find.byKey(const ValueKey('store-terms-read-1')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('store-terms-read-page')), findsOneWidget);
      expect(find.textContaining('hypothesis offered for testing'),
          findsOneWidget);
      expect(
        find.text(
            'Your purchase unlocks writing based on this idea. Agreeing saves that you have read this notice.'),
        findsOneWidget,
      );
      expect(find.text('I Agree · Continue'), findsWidgets);
      await t.tap(find.byKey(const ValueKey('store-terms-read-back')));
      await t.pumpAndSettle();
      expect(find.text('2 of 2'), findsOneWidget);
      final secondOrbs = t
          .widgetList<Image>(find.descendant(
            of: find.byKey(const ValueKey('store-terms-orb')),
            matching: find.byType(Image),
          ))
          .map((image) => (image.image as AssetImage).assetName)
          .toList();
      expect(
        secondOrbs,
        grove
            ? isEmpty
            : equals(['assets/subscribe_notice/classic_step2_hero.webp']),
      );
      if (grove) {
        expect(find.byKey(const ValueKey('store-terms-grove-plants')),
            findsOneWidget);
      }
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('nwsb_terms_subscription'), isNull);

      await t.tap(find.byKey(const ValueKey('store-terms-back')));
      await t.pumpAndSettle();
      expect(find.text('1 of 2'), findsOneWidget);

      await t.fling(
        find.byKey(const ValueKey('store-terms-pages')),
        const Offset(-300, 0),
        1000,
      );
      await t.pumpAndSettle();
      expect(find.text('2 of 2'), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('store-terms-read-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('store-terms-read-agree')));
      await t.pumpAndSettle();
      expect(prefs.getString('nwsb_terms_subscription'), '1');
      expect(find.text('Store content'), findsOneWidget);

      await askStoreTerms(
        nav.currentState!.overlay!.context,
        which: 'subscription',
        head: 'Before you subscribe',
      );
      await t.pumpAndSettle();
      expect(find.text('1 of 2'), findsNothing);

      final other = askStoreTerms(
        nav.currentState!.overlay!.context,
        which: 'word',
        head: 'Words described by sound',
      );
      await t.pumpAndSettle();
      expect(find.text('DESCRIBED'), findsOneWidget);
      await t.tap(find.text('Not Now'));
      await t.pumpAndSettle();
      await other;
      expect(prefs.getString('nwsb_terms_word'), isNull);
    });

    for (final method in ['Not Now', 'Close', 'Back']) {
      testWidgets('$theme: $method dismisses without saving consent',
          (t) async {
        await Settings.instance.setTopPicksSkin(grove);
        await _open(t);
        if (method == 'Close') {
          await _next(t);
          await t.tap(find.byKey(const ValueKey('store-terms-close')));
        } else if (method == 'Back') {
          await t.binding.handlePopRoute();
        } else {
          await t.tap(find.text('Not Now'));
        }
        await t.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Store content'), findsNothing);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('nwsb_terms_subscription'), isNull);
      });
    }

    testWidgets('$theme: store host opens the notice and keeps the store',
        (t) async {
      await Settings.instance.setTopPicksSkin(grove);
      await _open(
        t,
        which: 'ebooks',
        head: 'Ebooks described by sound',
        host: true,
      );
      expect(find.text('EBOOKS'), findsOneWidget);
      await t.drag(
        find.byKey(const ValueKey('store-terms-next')),
        const Offset(230, 0),
      );
      await t.pumpAndSettle();
      expect(find.text('2 of 2'), findsOneWidget);
      await t.tap(find.text('I Agree · Continue'));
      await t.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('nwsb_terms_ebooks'), '1');
      expect(find.text('Store content'), findsOneWidget);
    });

    for (final size in [
      const Size(320, 568),
      const Size(360, 780),
      const Size(430, 932),
      const Size(1024, 1366),
    ]) {
      final width = size.width.toInt();
      final height = size.height.toInt();
      testWidgets('$theme: fits $width x $height', (t) async {
        await Settings.instance.setTopPicksSkin(grove);
        await _open(
          t,
          size: size,
          head: 'Before you enter the store',
          textScale: size.width == 360 ? 1.3 : 1,
        );
        expect(t.takeException(), isNull);
        await _next(t);
        expect(t.takeException(), isNull);
        expect(find.text('I Agree · Continue').hitTestable(), findsOneWidget);
        expect(find.text('Not Now').hitTestable(), findsOneWidget);
        expect(find.text('Read it').hitTestable(), findsOneWidget);
      });
    }
  }

  final out = Platform.environment['STORE_TERMS_SHOTS'];
  testWidgets('render notice and intro guide', (t) async {
    Directory(out!).createSync(recursive: true);

    Future<void> save(String name) async {
      await t.runAsync(() async {
        final context = t.element(find.byKey(_shot));
        final images = t.widgetList<Image>(find.byType(Image)).toList();
        for (final image in images) {
          if (context.mounted) {
            await precacheImage(image.image, context);
          }
        }
      });
      await t.pump();
      await t.runAsync(() async {
        final boundary =
            t.renderObject<RenderRepaintBoundary>(find.byKey(_shot));
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    for (final grove in [false, true]) {
      await Settings.instance.setTopPicksSkin(grove);
      await t.pumpWidget(const SizedBox());
      await _open(t);
      final theme = grove ? 'grove' : 'classic';
      await save('subscription-$theme-1');
      await t.tap(find.byKey(const ValueKey('store-terms-read-0')));
      await t.pumpAndSettle();
      await save('subscription-$theme-1-read');
      await t.tap(find.byKey(const ValueKey('store-terms-read-back')));
      await t.pumpAndSettle();
      await _next(t);
      await save('subscription-$theme-2');
      await t.tap(find.byKey(const ValueKey('store-terms-read-1')));
      await t.pumpAndSettle();
      await save('subscription-$theme-2-read');
    }

    await Settings.instance.setTopPicksSkin(false);
    await t.pumpWidget(const SizedBox());
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    await t.pumpWidget(
      RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Inter'),
          home: IntroGuideScreen(
            pages: kEarnGuidePages,
            onDone: () {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await save('intro-guide');
    await t.pumpWidget(const SizedBox());
  }, skip: out == null);
}
