import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/notifications/notif_art.dart';
import 'package:nowssb/features/notifications/notif_categories.dart';
import 'package:nowssb/features/notifications/notif_center.dart';

void main() {
  test('every notification kind has its own picture file', () {
    final seen = <String>{};
    for (final key in NotifArt.keys) {
      final file = File('assets/icons/notif/pictures/$key.jpg');
      expect(file.existsSync(), isTrue, reason: key);
      expect(file.lengthSync(), greaterThan(20000), reason: key);
      expect(seen.add(key), isTrue);
      expect(NotifArt.drawable(key), '@drawable/notif_pic_$key');
    }
    expect(seen.length, NotifArt.keys.length);
  });

  test('picture keys follow the notice meaning', () {
    expect(NotifArt.keyFor(categoryId: 'rewards', title: 'Go collect'), 'rewards');
    expect(NotifArt.keyFor(categoryId: 'rewards', title: 'Your daily spin is ready'), 'daily_spin');
    expect(NotifArt.keyFor(categoryId: 'word_of_day', title: 'Time for Morning sit', route: 'routine:1'), 'routine');
    expect(NotifArt.keyFor(categoryId: 'word_of_day', title: 'Word of the day · Ananda'), 'word_of_day');
    expect(NotifArt.keyFor(categoryId: 'inbox', kind: 'reader', route: 'reader:om'), 'reader');
    expect(NotifArt.keyFor(categoryId: 'inbox', title: 'NowssB update'), 'app_update');
    expect(NotifArt.keyFor(categoryId: 'streak'), 'streak');
    expect(NotifArt.keyFor(categoryId: 'weekly'), 'weekly');
    expect(NotifArt.keyFor(categoryId: 'requests'), 'requests');
    expect(NotifArt.keyFor(categoryId: 'new_content', route: 'ebooks'), 'new_content');
    expect(NotifArt.keyFor(categoryId: 'subscription'), 'subscription');
    expect(NotifArt.keyFor(categoryId: 'offers'), 'offers');
    expect(NotifArt.keyFor(categoryId: 'inbox'), 'inbox');
  });

  test('notification details use a big picture and no large icon', () {
    final details = NotifCenter.details(
      NotifCategories.rewards,
      'Go collect',
      'You earned 5 coins. Open them and collect.',
    );
    expect(details.largeIcon, isNull);
    expect(details.styleInformation, isA<BigPictureStyleInformation>());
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
