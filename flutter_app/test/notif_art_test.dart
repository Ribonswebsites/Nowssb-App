import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/notifications/notif_art.dart';
import 'package:nowssb/features/notifications/notif_categories.dart';
import 'package:nowssb/features/notifications/notif_center.dart';

void main() {
  test('every dedicated notification picture has its own file', () {
    final seen = <String>{};
    for (final key in NotifArt.keys) {
      final file = File('assets/icons/notif/pictures/$key.jpg');
      expect(file.existsSync(), isTrue, reason: key);
      expect(file.lengthSync(), greaterThan(20000), reason: key);
      expect(seen.add(key), isTrue);
      expect(NotifArt.drawable(key), '@drawable/notif_pic_$key');
    }
    expect(seen.length, NotifArt.keys.length);
    expect(File('assets/icons/notif/pictures/daily_spin.jpg').existsSync(), isFalse);
    expect(File('assets/icons/notif/pictures/offers.jpg').existsSync(), isFalse);
    expect(NotifArt.drawable('daily_spin'), isNull);
    expect(NotifArt.drawable('offers'), isNull);
    expect(NotifArt.drawable('reader'), isNull);
  });

  test('picture keys follow the notices the app actually sends', () {
    expect(NotifArt.keyFor(categoryId: 'rewards', title: 'Go collect', kind: 'coins'), 'rewards');
    expect(NotifArt.keyFor(categoryId: 'rewards', title: 'Your daily spin is ready'), '');
    expect(NotifArt.keyFor(categoryId: 'word_of_day', title: 'Time for Morning sit', route: 'routine:1'), 'routine');
    expect(NotifArt.keyFor(categoryId: 'word_of_day', title: 'Word of the day · Ananda'), 'word_of_day');
    expect(NotifArt.keyFor(categoryId: 'inbox', title: 'NowssB update'), 'app_update');
    expect(NotifArt.keyFor(categoryId: 'streak'), 'streak');
    expect(NotifArt.keyFor(categoryId: 'weekly'), 'weekly');
    expect(NotifArt.keyFor(categoryId: 'requests', kind: 'request_done'), 'requests');
    expect(NotifArt.keyFor(categoryId: 'new_content', route: 'ebooks'), 'new_content');
    expect(NotifArt.keyFor(categoryId: 'subscription'), 'subscription');
    expect(NotifArt.keyFor(categoryId: 'inbox', kind: 'admin'), 'inbox');
    expect(NotifArt.keyFor(categoryId: 'offers', kind: 'broadcast'), '');
    expect(NotifArt.keyFor(categoryId: 'inbox', kind: 'gift'), '');
    expect(NotifArt.keyFor(categoryId: 'rewards', kind: 'gift'), '');
    expect(NotifArt.keyFor(categoryId: 'inbox', kind: 'reader', title: 'Back to “Om”'), '');
    expect(NotifArt.keyFor(categoryId: 'gifts'), '');
    expect(NotifArt.keyFor(categoryId: 'unknown'), '');
  });

  test('notification details use a big picture only when one is dedicated', () {
    final details = NotifCenter.details(
      NotifCategories.rewards,
      'Go collect',
      'You earned 5 coins. Open them and collect.',
      kind: 'coins',
    );
    expect(details.largeIcon, isNull);
    expect(details.styleInformation, isA<BigPictureStyleInformation>());
    final spin = NotifCenter.details(
      NotifCategories.rewards,
      'Your daily spin is ready',
      'Open NowssB and take today’s spin or scratch.',
    );
    expect(spin.styleInformation, isA<BigTextStyleInformation>());
    final offers = NotifCenter.details(
      NotifCategories.offers,
      'News',
      'A note from NowssB.',
      kind: 'broadcast',
    );
    expect(offers.styleInformation, isA<BigTextStyleInformation>());
    final plain = NotifCenter.details(
      NotifCategories.rewards,
      'Go collect',
      'You earned 5 coins. Open them and collect.',
      picture: '',
    );
    expect(plain.largeIcon, isNull);
    expect(plain.styleInformation, isA<BigTextStyleInformation>());
  });
}
