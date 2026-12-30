import '../shell/tablet.dart';
import 'package:flutter/material.dart';

import '../data/notifications.dart';
import '../features/notifications/notif_router.dart';
import '../widgets/nwsb_coin_fly.dart';
import '../widgets/nwsb_icon.dart';
import 'notifications_settings.dart';
import 'package:nowssb/data/app_haptics.dart';

Future<void> showNotificationsSheet(BuildContext context) {
  AppHaptics.light();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Notifications',
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, anim, secondary) {
      return const TabletSheet(child: NotificationsSheet());
    },
    transitionBuilder: (context, anim, secondary, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(opacity: curved, child: child);
    },
  );
}

class NotificationsSheet extends StatelessWidget {
  const NotificationsSheet({super.key});

  void _openSettings(BuildContext context) {
    final nav = Navigator.of(context);
    nav.pop();
    AppHaptics.medium();
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      nav.push(MaterialPageRoute<void>(builder: (_) => const NotificationsSettingsPage()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 420, maxHeight: maxH),
            child: ListenableBuilder(
              listenable: NotifStore.instance,
              builder: (context, _) {
                final store = NotifStore.instance;
                final feed = store.feed;
                return Material(
                  color: const Color(0xFFF7F7F8),
                  borderRadius: BorderRadius.circular(28),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Notifications',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1A1A1C),
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => _openSettings(context),
                              icon: const NwsbIcon(NwsbMarks.gear, size: 20, color: Color(0xFF1A1A1C)),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close_rounded, color: Color(0xFF1A1A1C)),
                            ),
                          ],
                        ),
                      ),
                      if (feed.isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 28, 20, 36),
                          child: Text(
                            store.master ? 'Nothing new.' : 'Notifications are off.',
                            style: const TextStyle(fontSize: 15, color: Color(0xFF8A8A90)),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                            itemCount: feed.length,
                            separatorBuilder: (_, __) => const Divider(height: 1, indent: 64, color: Color(0xFFE6E6EA)),
                            itemBuilder: (context, i) {
                              final n = feed[i];
                              return _NoteRow(
                                item: n,
                                onTap: () {
                                  Navigator.of(context).pop();
                                  NotifRouter.instance.openItem(n);
                                },
                              );
                            },
                          ),
                        ),
                      if (feed.isNotEmpty)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () {
                              store.clearAll();
                              AppHaptics.medium();
                            },
                            child: const Text(
                              'Clear all',
                              style: TextStyle(color: Color(0xFF1A1A1C), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.item, required this.onTap});

  final NotifItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            _KindMark(type: item.type),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1C),
                    ),
                  ),
                  if (item.body.isNotEmpty)
                    Text(
                      item.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF8A8A90), height: 1.3),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              NotifStore.ago(item.at),
              style: const TextStyle(fontSize: 12, color: Color(0xFF8A8A90)),
            ),
          ],
        ),
      ),
    );
  }
}

class _KindMark extends StatelessWidget {
  const _KindMark({required this.type});
  final String type;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: Center(
        child: type == 'coins'
            ? const NwsbCoinDisc(size: 22)
            : NwsbIcon(_markFor(type), size: 22, color: const Color(0xFF1A1A1C)),
      ),
    );
  }

  static String _markFor(String type) => switch (type) {
        'update' => NwsbMarks.word,
        'orders' || 'delivery' || 'cart' => NwsbMarks.bag,
        'subscription' => NwsbMarks.crown,
        'offers' => NwsbMarks.trending,
        'routine' => NwsbMarks.hourglass,
        'streak' => NwsbMarks.features,
        'messages' => NwsbMarks.bell,
        _ => NwsbMarks.bell,
      };
}
