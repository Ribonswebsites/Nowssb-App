/// Phone notification when a newer Flutter build is published.
///
/// The in-app popup only exists while the app is open. This posts one
/// Android notification per build, and a background check repeats the
/// look-up about once an hour so the phone tells you without opening NowssB.
library;

import 'dart:io';

import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'app_update.dart';

const _task = 'nwsbFlutterUpdate';
const _unique = 'nwsb-flutter-update';
const _once = 'nwsb-flutter-update-once';
const _pref = 'nwsb_update_notified_build';
const _channel = 'nwsb_app_update';
const _nid = 91021;

@pragma('vm:entry-point')
void nwsbUpdateDispatcher() {
  Workmanager().executeTask((task, _) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();
      if (task == _task) {
        final newer = await NwsbAppUpdate.findNewer();
        if (newer != null) await notifyUpdateAvailable(newer.build);
        await _armNext(const Duration(minutes: 15));
      }
    } catch (_) {}
    return true;
  });
}

/// Arms the background check. No-op off Android. Safe to call on every launch.
Future<void> registerUpdateWatch() async {
  if (kIsWeb || !Platform.isAndroid) return;
  try {
    await Workmanager().initialize(nwsbUpdateDispatcher);
    await Workmanager().registerPeriodicTask(
      _unique,
      _task,
      // Android's minimum periodic interval. An hour, plus Doze, is why the
      // "NowssB update" notice used to appear only after the app was opened.
      frequency: const Duration(minutes: 15),
      initialDelay: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
    // A one-off chain keeps checking after the app is closed. Periodic work
    // alone is what Android was dropping until the next open.
    await _armNext(const Duration(minutes: 15));
  } catch (e) {
    debugPrint('NowssB update watch: $e');
  }
}

Future<void> _armNext(Duration delay) async {
  await Workmanager().registerOneOffTask(
    _once,
    _task,
    initialDelay: delay,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.replace,
  );
}

/// One notification for [build]. A later build notifies again. The same
/// build does not.
Future<void> notifyUpdateAvailable(int build) async {
  if (kIsWeb || !Platform.isAndroid) return;
  if (build <= NwsbAppUpdate.currentBuild) return;
  final prefs = await SharedPreferences.getInstance();
  if ((prefs.getInt(_pref) ?? 0) >= build) return;
  final plugin = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@drawable/ic_stat_nowssb');
  await plugin.initialize(const InitializationSettings(android: androidInit));
  final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  const channel = AndroidNotificationChannel(
    _channel,
    'App updates',
    description: 'When a new NowssB version is ready to install',
    importance: Importance.high,
  );
  await android?.createNotificationChannel(channel);
  // Asking here used to run inside Workmanager's background isolate, where
  // there is no Activity. The request failed, the notice was dropped, and
  // the same build was tried again only after the app was opened.
  final enabled = await android?.areNotificationsEnabled();
  if (enabled == false) return;
  const title = 'NowssB update';
  const body = 'A new version is ready. Open the app to install it.';
  Future<void> show({required bool picture}) {
    return plugin.show(
      _nid,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel,
          'App updates',
          channelDescription: 'When a new NowssB version is ready to install',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@drawable/ic_stat_nowssb',
          color: const Color(0xFF111111),
          styleInformation: picture
              ? const BigPictureStyleInformation(
                  DrawableResourceAndroidBitmap('@drawable/notif_pic_app_update'),
                  contentTitle: title,
                  summaryText: body,
                  hideExpandedLargeIcon: true,
                )
              : const BigTextStyleInformation(body, contentTitle: title),
        ),
      ),
    );
  }

  try {
    await show(picture: true);
  } catch (_) {
    // A missing picture must never block the update notice.
    await show(picture: false);
  }
  await prefs.setInt(_pref, build);
}
