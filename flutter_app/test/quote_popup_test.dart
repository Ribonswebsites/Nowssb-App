/// Today's Quote pop-up: once per local day per account, manual open any
/// time, and the wave's poster painted on the very first frame.
@Timeout(Duration(seconds: 90))
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/quote_film.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/quotes_live.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';

final _popup = find.byKey(const ValueKey('daily-quote-popup'));

final _poster = find.byWidgetPredicate((w) =>
    w is Image &&
    w.image is AssetImage &&
    (w.image as AssetImage).assetName == QuoteFilm.poster);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVideoPlatform platform;

  setUpAll(() {
    platform = FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    platform.reset();
    await QuoteFilm.debugReset();
  });

  tearDown(QuoteFilm.debugReset);

  late BuildContext ctx;

  Future<void> pumpHost(WidgetTester t, {Size size = const Size(390, 844)}) async {
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Builder(builder: (c) {
        ctx = c;
        return const Scaffold(body: SizedBox.expand());
      }),
    ));
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> close(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('daily-quote-close')));
    await settle(t);
    expect(_popup, findsNothing);
  }

  final day1 = DateTime(2026, 11, 17, 9);
  final day1Late = DateTime(2026, 11, 17, 23, 50);
  final day2 = DateTime(2026, 11, 18, 0, 5);

  testWidgets('shows once per local day, again the next day', (t) async {
    await pumpHost(t);

    showDailyQuoteIfNeeded(ctx, now: day1, uid: 'u1');
    await settle(t);
    expect(_popup, findsOneWidget);
    await close(t);

    // Re-opening the app / home the same day: nothing.
    showDailyQuoteIfNeeded(ctx, now: day1Late, uid: 'u1');
    await settle(t);
    expect(_popup, findsNothing);

    // Next calendar day: once again.
    showDailyQuoteIfNeeded(ctx, now: day2, uid: 'u1');
    await settle(t);
    expect(_popup, findsOneWidget);
    await close(t);
  });

  testWidgets('the day is claimed before the card opens (app killed while open)',
      (t) async {
    await pumpHost(t);
    showDailyQuoteIfNeeded(ctx, now: day1, uid: 'u1');
    await settle(t);
    expect(_popup, findsOneWidget);
    // Not closed — as if the app were swiped away now.
    final p = await SharedPreferences.getInstance();
    expect(p.getString(dailyQuoteShownKey('u1')), '2026-11-17');
    expect(await dailyQuoteDue(now: day1Late, uid: 'u1'), isFalse);
    await close(t);
  });

  testWidgets('two shells asking at once open a single card', (t) async {
    await pumpHost(t);
    showDailyQuoteIfNeeded(ctx, now: day1, uid: 'u1');
    showDailyQuoteIfNeeded(ctx, now: day1, uid: 'u1');
    await settle(t);
    expect(_popup, findsOneWidget);
    await close(t);
  });

  testWidgets('each account has its own day mark', (t) async {
    await pumpHost(t);
    showDailyQuoteIfNeeded(ctx, now: day1, uid: 'u1');
    await settle(t);
    await close(t);
    expect(await dailyQuoteDue(now: day1, uid: 'u1'), isFalse);
    expect(await dailyQuoteDue(now: day1, uid: 'u2'), isTrue);
  });

  testWidgets('opening it by hand works any time', (t) async {
    await pumpHost(t);
    showDailyQuoteIfNeeded(ctx, now: day1, uid: 'u1');
    await settle(t);
    await close(t);

    showTodayQuote(ctx, now: day1Late);
    await settle(t);
    expect(_popup, findsOneWidget);
    await t.tap(find.byKey(const ValueKey('daily-quote-x')));
    await settle(t);
    expect(_popup, findsNothing);
  });

  testWidgets('poster is on screen at the first frame, before any video',
      (t) async {
    await pumpHost(t);
    showTodayQuote(ctx, now: day1);
    await t.pump(); // route pushed
    await t.pump(); // first frame of the card
    expect(_popup, findsOneWidget);
    expect(_poster, findsOneWidget);
    // The poster stays underneath once the film is up: no blank gap.
    await settle(t);
    expect(QuoteFilm.controller.value, isNotNull);
    expect(_poster, findsOneWidget);
    await close(t);
    await t.pump(const Duration(milliseconds: 50));
    expect(QuoteFilm.controller.value, isNull,
        reason: 'the decoder is given back once the card closes');
  });

  testWidgets('warmDailyQuote opens the film before the card on a due day',
      (t) async {
    await pumpHost(t);
    await warmDailyQuote(ctx);
    await settle(t);
    expect(QuoteFilm.controller.value, isNotNull);
    expect(QuoteFilm.controller.value!.value.isInitialized, isTrue);
    QuoteFilm.release();
    await settle(t);
  });

  testWidgets('no typo, no italic serif', (t) async {
    await pumpHost(t);
    showTodayQuote(ctx, now: day1);
    await settle(t);
    expect(find.textContaining('Quate'), findsNothing);
    expect(find.text("TODAY'S QUOTE"), findsOneWidget);
    expect(find.text('Open Quotes'), findsOneWidget);
    for (final e in find.descendant(of: _popup, matching: find.byType(Text)).evaluate()) {
      final s = (e.widget as Text).style;
      expect(s?.fontStyle == FontStyle.italic, isFalse);
      if (s?.fontFamily != null) expect(s!.fontFamily, 'DM Sans');
    }
    await close(t);
  });

  testWidgets('closes on an outside tap, a swipe down and back', (t) async {
    await pumpHost(t);
    showTodayQuote(ctx, now: day1);
    await settle(t);
    await t.tapAt(const Offset(4, 4));
    await settle(t);
    expect(_popup, findsNothing, reason: 'outside tap');

    showTodayQuote(ctx, now: day1);
    await settle(t);
    await t.fling(find.byKey(const ValueKey('daily-quote-save')), const Offset(0, 400), 1500);
    await settle(t);
    expect(_popup, findsNothing, reason: 'swipe down');

    showTodayQuote(ctx, now: day1);
    await settle(t);
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
      (_) {},
    );
    await settle(t);
    expect(_popup, findsNothing, reason: 'back');
  });

  testWidgets('phones show only the film and the quote', (t) async {
    await pumpHost(t);
    showTodayQuote(ctx, now: day1);
    await settle(t);
    expect(find.byKey(const ValueKey('daily-quote-side')), findsNothing);
    expect(find.byKey(const ValueKey('daily-quote-week')), findsNothing);
    expect(find.byKey(const ValueKey('daily-quote-thoughts')), findsNothing);
    expect(find.byKey(const ValueKey('daily-quote-close')), findsOneWidget);
    await close(t);
  });

  testWidgets('a thought is saved with the day and shown on the next open',
      (t) async {
    await pumpHost(t, size: const Size(820, 1180));
    showTodayQuote(ctx, now: day1);
    await settle(t);
    await t.tap(find.byKey(const ValueKey('daily-quote-tab-thoughts')));
    await settle(t);
    await t.enterText(find.byKey(const ValueKey('daily-quote-thought-field')), 'Words can heal.');
    await t.ensureVisible(find.byKey(const ValueKey('daily-quote-thought-save')));
    await t.tap(find.byKey(const ValueKey('daily-quote-thought-save')));
    await settle(t);
    expect(find.byKey(const ValueKey('daily-quote-thought-text')), findsOneWidget);
    await close(t);

    showTodayQuote(ctx, now: day1Late);
    await settle(t);
    await t.tap(find.byKey(const ValueKey('daily-quote-tab-thoughts')));
    await settle(t);
    expect(find.text('Words can heal.'), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-quote-thought-field')), findsNothing);
    await close(t);

    // Per account.
    final p = await SharedPreferences.getInstance();
    expect(p.getString(quoteThoughtsKey()), contains('2026-11-17'));
  });

  testWidgets('the week strip marks opened days and brings back that day',
      (t) async {
    await pumpHost(t, size: const Size(1180, 820));
    // Opened on the 17th...
    showTodayQuote(ctx, now: day1);
    await settle(t);
    await close(t);
    // ...and again on the 18th: the 17th is marked and opens its own line.
    showTodayQuote(ctx, now: day2);
    await settle(t);
    final seen = await SharedPreferences.getInstance()
        .then((p) => p.getString(quoteSeenKey()) ?? '');
    expect(seen, contains('2026-11-17'));
    expect(seen, contains('2026-11-18'));
    expect(find.byKey(const ValueKey('daily-quote-day-2026-11-12')), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-quote-day-2026-11-19')), findsNothing,
        reason: 'no future days');
    await t.tap(find.byKey(const ValueKey('daily-quote-day-2026-11-17')));
    await settle(t);
    expect(find.text('TUE, 17 NOV'), findsOneWidget);
    expect(find.byKey(const ValueKey('daily-quote-text-2026-11-17')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('daily-quote-back-today')));
    await settle(t);
    expect(find.text("TODAY'S QUOTE"), findsOneWidget);
    await close(t);
  });

  for (final s in const [Size(390, 844), Size(844, 390), Size(820, 1180), Size(1180, 820)]) {
    testWidgets('fits without overflow at ${s.width.toInt()}x${s.height.toInt()} and 1.3x text',
        (t) async {
      t.view.physicalSize = s * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: Builder(builder: (c) {
          ctx = c;
          return const Scaffold(body: SizedBox.expand());
        }),
      ));
      showTodayQuote(ctx, now: day1);
      await settle(t);
      expect(_popup, findsOneWidget);
      expect(t.takeException(), isNull);
      final r = t.getRect(_popup);
      expect(r.left >= 0 && r.right <= s.width && r.top >= 0 && r.bottom <= s.height, isTrue,
          reason: '$r inside $s');
      final tablet = s.shortestSide >= 600;
      expect(find.byKey(const ValueKey('daily-quote-side')), tablet ? findsOneWidget : findsNothing);
      if (tablet) {
        final side = t.getRect(find.byKey(const ValueKey('daily-quote-side')));
        expect(side.left > r.right && side.right <= s.width, isTrue,
            reason: 'extras on the right: $side');
        await t.tap(find.byKey(const ValueKey('daily-quote-tab-thoughts')));
        await settle(t);
        expect(find.byKey(const ValueKey('daily-quote-thoughts')), findsOneWidget);
        expect(t.takeException(), isNull);
      } else if (s.width > s.height) {
        expect(find.byKey(const ValueKey('daily-quote-left')), findsOneWidget,
            reason: 'film beside the quote on a phone on its side');
      }
      await t.tap(find.byKey(const ValueKey('daily-quote-x')));
      await settle(t);
    });
  }
}
