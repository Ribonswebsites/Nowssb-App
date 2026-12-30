/// The one place a NowssB phone notification is drawn.
///
/// Every source goes through [NotifCenter.present]: server pushes (FCM,
/// foreground and background), the inbox watch, and in-app events. It
/// applies, in order: signed in · category switch · promo-to-admin · quiet
/// hours (promos dropped, everything else silent) · de-duplication — then
/// draws on the category's own Android channel with a tap route.
///
/// Locally scheduled notifications (notif_scheduler.dart) are drawn by
/// Android at their time; they were checked against the same rules when
/// they were planned.
library;

import 'dart:async';
import 'dart:convert';

import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notif_art.dart';
import 'notif_categories.dart';
import 'notif_prefs.dart';
import 'notif_router.dart';

class NwsbNotice {
  const NwsbNotice({
    required this.category,
    required this.title,
    required this.body,
    this.route,
    this.key = '',
    this.kind = '',
    bool? promo,
  }) : _promo = promo;

  final NotifCategory category;
  final String title;
  final String body;
  final String? route;

  /// Server `type` / `kind`, used to pick the matching big-picture image.
  final String kind;

  /// Stable id for de-duplication (server nid, inbox doc id, schedule key).
  final String key;
  final bool? _promo;
  bool get promo => _promo ?? category.promo;

  String get effectiveRoute => (route == null || route!.isEmpty) ? category.defaultRoute : route!;

  /// From an FCM message: the new data-only format (data.nwsb == '1') or an
  /// older one (type/title/body/route in data, maybe a notification block).
  static NwsbNotice fromRemote(RemoteMessage m) {
    final d = m.data;
    final cat = d['nwsb'] == '1'
        ? NotifCategories.byId('${d['cat'] ?? ''}')
        : NotifCategories.forKind('${d['type'] ?? ''}');
    return NwsbNotice(
      category: cat,
      title: '${d['title'] ?? m.notification?.title ?? 'NowssB'}',
      body: '${d['body'] ?? m.notification?.body ?? ''}',
      route: '${d['route'] ?? ''}',
      key: '${d['nid'] ?? m.messageId ?? ''}',
      kind: '${d['type'] ?? d['kind'] ?? d['cat'] ?? ''}',
      promo: d['promo'] == null ? null : d['promo'] == '1',
    );
  }

  String payload() => jsonEncode({'route': effectiveRoute, 'cat': category.id});
}

/// Why [NotifCenter.decide] said no (null = show).
enum NotifSkip { signedOut, switchedOff, adminPromo, quietPromo, duplicate, planned }

class NotifCenter {
  NotifCenter._();
  static final NotifCenter instance = NotifCenter._();

  static const kPlanned = 'nwsb_notif_planned';
  static const icon = '@drawable/ic_stat_nowssb';

  final plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool get ready => _ready;

  /// Foreground set-up: plugin, channels, permission, tap handling.
  Future<void> init({bool requestPermission = true}) async {
    if (_ready) return;
    try {
      await plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings(icon)),
        onDidReceiveNotificationResponse: (r) => _onTap(r.payload),
      );
      await ensureChannels(plugin);
      final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (requestPermission) await android?.requestNotificationsPermission();
      _ready = true;
      final launch = await plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _onTap(launch!.notificationResponse?.payload);
      }
    } catch (e) {
      debugPrint('NowssB notifications init: $e');
    }
  }

  static Future<void> ensureChannels(FlutterLocalNotificationsPlugin plugin) async {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final c in NotifCategories.all) {
      await android.createNotificationChannel(c.channel);
    }
    // The single catch-all channel of older builds ("NowssB": practice,
    // offers and account in one) — replaced by the per-category ones.
    try {
      await android.deleteNotificationChannel('nowssb_alerts');
    } catch (_) {}
  }

  void _onTap(String? payload) {
    if (payload == null || payload.isEmpty) return;
    String? route;
    try {
      final v = jsonDecode(payload);
      if (v is Map) {
        route = '${v['route'] ?? ''}';
        if (route.isEmpty) route = NotifCategories.byId('${v['cat'] ?? ''}').defaultRoute;
      }
    } catch (_) {
      // Older payloads were the bare kind ('routine', 'streak', …).
      route = NotifCategories.forKind(payload).defaultRoute;
    }
    NotifRouter.instance.open(route);
  }

  /// Taps on pushes Android drew itself (older-format messages).
  Future<void> bindPushTaps() async {
    try {
      FirebaseMessaging.onMessageOpenedApp.listen((m) => NotifRouter.instance.open(NwsbNotice.fromRemote(m).effectiveRoute));
      final first = await FirebaseMessaging.instance.getInitialMessage();
      if (first != null) NotifRouter.instance.open(NwsbNotice.fromRemote(first).effectiveRoute);
    } catch (e) {
      debugPrint('NowssB push taps: $e');
    }
  }

  /// The rules, without side effects except the de-dup ledger.
  static Future<NotifSkip?> decide(NwsbNotice n, NotifPrefs prefs, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    if (prefs.uid.isEmpty) return NotifSkip.signedOut;
    if (!prefs.isOn(n.category)) return NotifSkip.switchedOff;
    if (n.promo && prefs.isAdmin) return NotifSkip.adminPromo;
    if (n.promo && prefs.inQuiet(t)) return NotifSkip.quietPromo;
    if (await _wasPlanned(n, t)) return NotifSkip.planned;
    final fresh = await prefs.claim(key: n.key, title: n.title, body: n.body, now: t);
    return fresh ? null : NotifSkip.duplicate;
  }

  /// Draws [n] if the rules allow. Works in the FCM background isolate too
  /// ([background]: the plugin is set up on the spot).
  Future<bool> present(NwsbNotice n, {bool background = false}) async {
    final prefs = NotifPrefs.instance;
    await prefs.load(fresh: true);
    final skip = await decide(n, prefs);
    if (skip != null) return false;
    if (background && !_ready) {
      try {
        WidgetsFlutterBinding.ensureInitialized();
        DartPluginRegistrant.ensureInitialized();
        await plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings(icon)));
        await ensureChannels(plugin);
        _ready = true;
      } catch (_) {}
    } else if (!_ready) {
      return false;
    }
    final picture = NotifArt.keyFor(
      categoryId: n.category.id,
      kind: n.kind,
      title: n.title,
      route: n.effectiveRoute,
    );
    try {
      await plugin.show(
        idFor(n),
        n.title,
        n.body,
        NotificationDetails(
          android: details(
            n.category,
            n.title,
            n.body,
            silent: prefs.inQuiet(DateTime.now()),
            picture: picture,
            kind: n.kind,
            route: n.effectiveRoute,
          ),
        ),
        payload: n.payload(),
      );
      return true;
    } catch (e) {
      // A missing or unreadable picture must never drop the notice.
      try {
        await plugin.show(
          idFor(n),
          n.title,
          n.body,
          NotificationDetails(
            android: details(
              n.category,
              n.title,
              n.body,
              silent: prefs.inQuiet(DateTime.now()),
              picture: '',
            ),
          ),
          payload: n.payload(),
        );
        return true;
      } catch (e2) {
        debugPrint('NowssB notification show: $e / $e2');
        return false;
      }
    }
  }

  /// Same key → same Android id, so a repeat replaces rather than stacks.
  static int idFor(NwsbNotice n) {
    final k = n.key.isNotEmpty ? n.key : '${n.category.id}|${n.title}|${n.body}';
    final h = int.parse(NotifPrefs.textKey(k, ''), radix: 16);
    return 0x10000 + (h % 0x3fff0000);
  }

  static AndroidNotificationDetails details(NotifCategory c, String title, String body,
      {bool silent = false, String? logoPath, String? picture, String kind = '', String route = ''}) {
    // logoPath is ignored: the old headphone-face large icon on the right
    // is gone. The small status icon stays, and the expanded notice uses a
    // 16:9 big picture when one is available.
    final picKey = picture ??
        NotifArt.keyFor(categoryId: c.id, kind: kind, title: title, route: route);
    final drawable = NotifArt.drawable(picKey);
    final StyleInformation style = drawable == null
        ? BigTextStyleInformation(body, contentTitle: title)
        : BigPictureStyleInformation(
            DrawableResourceAndroidBitmap(drawable),
            contentTitle: title,
            summaryText: body,
            hideExpandedLargeIcon: true,
          );
    return AndroidNotificationDetails(
      c.channelId,
      c.channelName,
      channelDescription: c.sub,
      importance: c.importance,
      priority: c.priority,
      icon: icon,
      color: const Color(0xFFE8D5A3),
      styleInformation: style,
      category: switch (c.id) {
        'streak' || 'word_of_day' => AndroidNotificationCategory.reminder,
        'inbox' => AndroidNotificationCategory.message,
        'offers' => AndroidNotificationCategory.promo,
        'subscription' => AndroidNotificationCategory.status,
        _ => AndroidNotificationCategory.social,
      },
      groupKey: 'nowssb.${c.id}',
      silent: silent,
    );
  }

  /// Local notifications planned with the OS. If one of them has already
  /// been drawn by Android, the same text arriving in-app (e.g. a Reader
  /// reminder the app's own timer also noticed) is not drawn again.
  static Future<void> recordPlanned(Map<String, int> textKeyToAt) async {
    final p = await SharedPreferences.getInstance();
    // Keep the last two days of already-fired ones: they are the ones an
    // in-app copy could still duplicate.
    final keep = <String, int>{};
    final floor = DateTime.now().subtract(const Duration(hours: 48)).millisecondsSinceEpoch;
    try {
      final old = jsonDecode(p.getString(kPlanned) ?? '{}');
      if (old is Map) {
        old.forEach((k, v) {
          if (v is num && v.toInt() >= floor && v.toInt() <= DateTime.now().millisecondsSinceEpoch) keep['$k'] = v.toInt();
        });
      }
    } catch (_) {}
    await p.setString(kPlanned, jsonEncode({...keep, ...textKeyToAt}));
  }

  static Future<bool> _wasPlanned(NwsbNotice n, DateTime now) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = jsonDecode(p.getString(kPlanned) ?? '{}');
      if (raw is! Map) return false;
      final at = raw[NotifPrefs.textKey(n.title, n.body)];
      return at is num && at.toInt() <= now.millisecondsSinceEpoch + 60000;
    } catch (_) {
      return false;
    }
  }

}

/// FCM background isolate (registered in main.dart through
/// phone_notifications.dart). A message that carries a notification block
/// was already drawn by Android — drawing it again here was the second copy
/// of every push; only the de-dup ledger is updated for it.
@pragma('vm:entry-point')
Future<void> nwsbNotifBackground(RemoteMessage message) async {
  // Data-only pushes are drawn here, in a fresh isolate. Without the binding
  // and plugin registrant, SharedPreferences and the notification plugin
  // fail quietly and the phone shows nothing until NowssB is opened.
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  final n = NwsbNotice.fromRemote(message);
  if (message.notification != null) {
    await NotifPrefs.instance.remember(
        n.key.isEmpty ? 'fcm:${message.messageId}' : n.key, n.title, n.body, DateTime.now().millisecondsSinceEpoch);
    return;
  }
  await NotifCenter.instance.present(n, background: true);
}
