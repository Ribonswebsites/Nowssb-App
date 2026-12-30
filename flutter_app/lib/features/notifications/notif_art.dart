/// Big-picture artwork for Android notifications.
///
/// Each notification kind has its own 16:9 photograph. The files live in
/// assets/icons/notif/pictures/ and are copied into the APK as
/// drawable/notif_pic_<key> by tools/flutter-android.mjs, so a scheduled
/// alarm can draw them even when the Flutter isolate is not running.
library;

class NotifArt {
  NotifArt._();

  static const keys = <String>[
    'word_of_day',
    'streak',
    'weekly',
    'rewards',
    'daily_spin',
    'requests',
    'new_content',
    'subscription',
    'inbox',
    'offers',
    'reader',
    'routine',
    'app_update',
  ];

  /// Android drawable name for [key], or null when the key is unknown.
  static String? drawable(String? key) {
    if (key == null || key.isEmpty || !keys.contains(key)) return null;
    return '@drawable/notif_pic_$key';
  }

  /// Pick the picture that matches this notice. Unknown kinds fall back to
  /// the category picture; a missing file is handled by the caller.
  static String keyFor({
    required String categoryId,
    String kind = '',
    String title = '',
    String route = '',
  }) {
    final k = kind.toLowerCase();
    final t = title.toLowerCase();
    final r = route.toLowerCase();
    if (k.contains('update') || t.contains('nowssb update') || t.contains('new version')) {
      return 'app_update';
    }
    if (r.startsWith('routine') || t.startsWith('time for ')) return 'routine';
    if (k.contains('reader') || r.startsWith('reader') || r.startsWith('ebook')) {
      if (categoryId == 'new_content') return 'new_content';
      return 'reader';
    }
    if (t.contains('daily spin') ||
        t.contains('scratch') ||
        k.contains('spin') ||
        k.contains('scratch') ||
        k == 'daily_rewards') {
      return 'daily_spin';
    }
    switch (categoryId) {
      case 'word_of_day':
        return 'word_of_day';
      case 'streak':
        return 'streak';
      case 'weekly':
        return 'weekly';
      case 'rewards':
        return 'rewards';
      case 'requests':
        return 'requests';
      case 'new_content':
        return 'new_content';
      case 'subscription':
        return 'subscription';
      case 'offers':
        return 'offers';
      case 'inbox':
        return 'inbox';
      default:
        return 'inbox';
    }
  }
}
