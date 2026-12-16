// The meaning request's waiting state: offline, the card says
// "Saved. It will send when you are back online." and NOT "Requested"; once
// the server confirms the queued write it turns into "Requested".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/firebase.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/word_requests.dart';
import 'package:nowssb/features/meaning/meaning_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';

void main() {
  late FakeFirestore fs;

  setUpAll(() async {
    fs = await setUpFakeFirebase();
    await NwsbFirebase.start();
    expect(NwsbFirebase.ready, isTrue);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fs.docs.clear();
    fs.offline = false;
    fs.writes = 0;
    fakeSignedIn(true);
    await WordRequestStore.instance.debugClearPending();
  });

  Widget host(Word w) => MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Padding(padding: const EdgeInsets.all(16), child: MeaningAskCard(word: w)),
        ),
      );

  final word = Word.from({'key': 'ohayo', 'word': 'OHAYO'})!;

  testWidgets('offline: "Saved. It will send when you are back online.", then Requested once the server confirms', (t) async {
    fs.offline = true;
    await t.pumpWidget(host(word));
    await t.pump();
    await t.pump();
    expect(find.text('Request the meaning'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('meaning-button')));
    await t.pump();
    // The server does not answer within 12 s.
    await t.pump(const Duration(seconds: 13));
    await t.pump();

    expect(fs.writes, 1);
    expect(find.text('Saved. It will send when you are back online.'), findsOneWidget);
    expect(find.text('Requested'), findsNothing, reason: 'not confirmed yet, so not shown as requested');
    expect(find.textContaining('Requested.'), findsNothing);
    expect(await WordRequestStore.instance.meaningWaiting('Ohayo'), isTrue);
    expect(WordRequestStore.instance.hasOpen('Ohayo', 'meaning'), isFalse);

    // Back online: the queued write reaches the server. Only the metadata
    // changes (pending writes -> confirmed), the data stays the same.
    fs.confirmAll();
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }

    expect(find.text('Requested'), findsOneWidget);
    expect(find.text('Saved. It will send when you are back online.'), findsNothing);
    expect(find.textContaining('You will get a notification when the meaning of Ohayo is added.'), findsOneWidget);
    expect(await WordRequestStore.instance.meaningWaiting('Ohayo'), isFalse);
    expect(fs.writes, 1, reason: 'no second request');
  });

  testWidgets('online: the server confirms straight away, so it says Requested and never Saved', (t) async {
    await t.pumpWidget(host(word));
    await t.pump();
    await t.pump();
    await t.tap(find.byKey(const ValueKey('meaning-button')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Requested'), findsOneWidget);
    expect(find.text('Saved. It will send when you are back online.'), findsNothing);
  });
}
