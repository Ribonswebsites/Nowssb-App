// Verifies Checkout renders with zero background video, District-style layout,
// and zero platform-specific store labels (Google Play / Play / App Store / Apple)
// at both 390px@1.0x and 360px@1.3x.
// Set CHECKOUT_SHOTS=<dir> to render 01_checkout.png and 02_checkout_bottom.png.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/features/economy/money.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/cart_pages.dart';
import 'package:nowssb/widgets/page_shell.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';

const _forbidden = [
  'Google Play',
  'Play shows',
  'Play Store',
  'App Store',
  'Apple',
  'Pay on Google Play',
  'Buy on Google Play',
  'You pay on Google Play',
];

void _expectZeroPlatformStoreLabels(WidgetTester t) {
  for (final e in find.byType(Text).evaluate()) {
    final widget = e.widget as Text;
    final text = widget.data ?? widget.textSpan?.toPlainText() ?? '';
    final lower = text.toLowerCase();
    for (final bad in _forbidden) {
      expect(
        lower.contains(bad.toLowerCase()),
        isFalse,
        reason: 'Forbidden platform store label "$bad" found in visible text: "$text"',
      );
    }
  }
}

Future<void> _saveShot(WidgetTester t, GlobalKey key, String name) async {
  final dir = Platform.environment['CHECKOUT_SHOTS'];
  if (dir == null || dir.isEmpty) return;
  await t.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    final outDir = Directory(dir);
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
  });
}

void main() {
  SharedPreferences.setMockInitialValues({});
  setUpAll(() async {
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await setUpHomeRender();
  });

  Future<GlobalKey> mountCheckout(
    WidgetTester t, {
    required double width,
    required double textScale,
    double height = 844,
  }) async {
    FxBook.instance.country = 'IN';
    FxBook.instance.playCurrency = null;
    Entitlements.instance.debugSet(uid: 'u1');

    await t.runAsync(() async {
      for (final it in List<BagItem>.from(CartBag.instance.cart)) {
        await CartBag.instance.removeCart(it.id);
      }
      await CartBag.instance.addCart(
        BagItem(
          id: 'word:ohayo',
          kind: 'Word',
          title: 'Ohayo',
          subtitle: 'Japanese · Word',
          price: 99,
          image: '',
        ),
      );
    });

    t.view.physicalSize = Size(width * 2, height * 2);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    final key = GlobalKey();
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          textTheme: ThemeData.dark(useMaterial3: true).textTheme.apply(fontFamily: 'DM Sans'),
        ),
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, height),
            devicePixelRatio: 2.0,
            padding: const EdgeInsets.only(top: 24, bottom: 16),
            textScaler: TextScaler.linear(textScale),
          ),
          child: RepaintBoundary(
            key: key,
            child: const CheckoutPage(),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    return key;
  }

  testWidgets('Checkout 390px@1.0x: neutral labels, zero background video, District layout', (t) async {
    final key = await mountCheckout(t, width: 390, textScale: 1.0, height: 844);

    // Zero background video (does not mount PageShell)
    expect(find.byType(PageShell), findsNothing);
    // Neutral labels present
    expect(find.text('NOWSSB CHECKOUT'), findsOneWidget);
    expect(find.text('Ohayo'), findsOneWidget);
    expect(find.text('You pay'), findsOneWidget);
    expect(find.text('Pay now'), findsOneWidget);
    // Zero Google Play / Play / App Store / Apple labels
    _expectZeroPlatformStoreLabels(t);

    await _saveShot(t, key, '01_checkout');

    // Scroll to bottom to verify payment summary & plans banner
    final scrollable = find.byType(Scrollable).first;
    await t.drag(scrollable, const Offset(0, -420));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('See plans that include these'), findsOneWidget);
    _expectZeroPlatformStoreLabels(t);

    await _saveShot(t, key, '02_checkout_bottom');
  });

  testWidgets('Checkout 360px@1.3x: zero overflow and zero platform store labels', (t) async {
    await mountCheckout(t, width: 360, textScale: 1.3, height: 800);

    expect(find.byType(PageShell), findsNothing);
    expect(find.text('NOWSSB CHECKOUT'), findsOneWidget);
    expect(find.text('Ohayo'), findsOneWidget);
    expect(find.text('You pay'), findsOneWidget);
    expect(find.text('Pay now'), findsOneWidget);
    _expectZeroPlatformStoreLabels(t);
  });
}
