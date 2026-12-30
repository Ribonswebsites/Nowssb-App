import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/content.dart';
import 'package:nowssb/features/account/payout_details_page.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/about_page.dart';
import 'package:nowssb/screens/saved_words.dart';

const _viewports = <(String, Size, double)>[
  ('360x780', Size(360, 780), 1.0),
  ('360x780@1.3x', Size(360, 780), 1.3),
  ('390x844', Size(390, 844), 1.0),
  ('1024x768', Size(1024, 768), 1.0),
];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() {
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    EconomyApi.debugHandler = (name, data) async {
      return {
        'countryOk': true,
        'payoutAccount': {
          'country': 'IN',
          'methods': ['upi', 'bank_in'],
        },
        'balances': {
          'pendingINR': 420,
          'availableINR': 0,
          'minPayoutINR': 1250,
          'payoutDay': 10,
        },
        'lock': {'holdDays': 30},
      };
    };
  });

  tearDown(() {
    EconomyApi.debugHandler = null;
  });

  for (final (label, size, textScale) in _viewports) {
    testWidgets('Word Science renders cleanly without overflow at $label', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
            child: const AboutNowssbScreen(science: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Word Science'), findsOneWidget);
      expect(find.text('Why a word, said aloud'), findsOneWidget);
      expect(find.text('Open the Meaning Store'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Bank / payout details renders real form fields without overflow at $label', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
            child: const PayoutDetailsPage(),
          ),
        ),
      );
      // Even on the very first frame (before earnSummary completes), real form fields render.
      await tester.pump();
      expect(find.text('Bank / payout details'), findsOneWidget);
      expect(find.byKey(const Key('payout-holder')), findsOneWidget);
      expect(find.byKey(const Key('payout-save')), findsOneWidget);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('payout-method-upi')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Library (SavedWordsScreen) renders cleanly without overflow at $label', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
            child: const SavedWordsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Personalized for you'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
