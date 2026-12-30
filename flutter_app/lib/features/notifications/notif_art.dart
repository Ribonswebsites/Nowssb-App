/// Big-picture artwork for Android notifications.
///
/// Only notices the app actually sends get a picture. The files live in
/// assets/icons/notif/pictures/ and are copied into the APK as
/// drawable/notif_pic_<key> by tools/flutter-android.mjs, so a scheduled
/// alarm can draw them even when the Flutter isolate is not running.
/// A notice with no dedicated picture stays a plain text notification.
library;

class NotifArt {
  NotifArt._();

  static const keys = <String>[
    'word_of_day',
    'streak',
    'weekly',
    'rewards',
    'requests',
    'new_content',
    'subscription',
    'inbox',
    'routine',
    'app_update',
  ];

  /// Android drawable name for [key], or null when the key is unknown.
  static String? drawable(String? key) {
    if (key == null || key.isEmpty || !keys.contains(key)) return null;
    return '@drawable/notif_pic_$key';
  }

  /// Pick the picture that matches this notice. An empty string means the
  /// notice has no dedicated picture and should stay text-only.
  static String keyFor({
    required String categoryId,
    String kind = '',
    String title = '',
    String route = '',
  }) {
    final k = kind.toLowerCase();
    final t = title.toLowerCase();
    if (k.contains('update') || t.contains('nowssb update') || t.contains('new version')) {
      return 'app_update';
    }
    if (route.toLowerCase().startsWith('routine') || t.startsWith('time for ')) return 'routine';
    if (_textOnly(categoryId, k, t)) return '';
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
      case 'inbox':
        return 'inbox';
      default:
        return '';
    }
  }

  static bool _textOnly(String categoryId, String kind, String title) {
    if (categoryId == 'offers' || categoryId == 'gifts') return true;
    if (title.contains('daily spin') || title.contains('scratch')) return true;
    if (kind.contains('spin') ||
        kind.contains('scratch') ||
        kind == 'daily_rewards' ||
        kind == 'draw' ||
        kind.contains('gift') ||
        kind == 'broadcast' ||
        kind == 'offer' ||
        kind == 'offers' ||
        kind == 'promo' ||
        kind == 'orders' ||
        kind == 'reader') {
      return true;
    }
    return false;
  }
}
