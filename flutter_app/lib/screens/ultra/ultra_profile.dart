/// Normal #2 — Ultra Simple Profile: light page, round photo, name, plain
/// rows for the same real controls the Normal profile has, and Settings.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/profile_photo.dart';
import '../../features/earn/earnings_screen.dart';
import '../app_settings.dart';
import '../my_routine.dart';
import '../weather/weather_screen.dart';
import '../saved_words.dart';
import '../store/cart_pages.dart';
import '../subscription.dart';
import 'ultra_kit.dart';
import '../../theme/grove.dart';

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

class UltraProfile extends StatelessWidget {
  const UltraProfile({
    super.key,
    required this.displayName,
    required this.photo,
    required this.avatarUrl,
    required this.soundOn,
    required this.durationMinutes,
    required this.durationText,
    required this.reminderText,
    required this.memberSince,
    required this.onEditName,
    required this.onOpenPhotoChoices,
    required this.onToggleSound,
    required this.onStepDuration,
    required this.onPickReminder,
    required this.onOpenShop,
    required this.onSignOut,
  });

  final String displayName;
  final File? photo;
  final String? avatarUrl;
  final bool soundOn;
  final int durationMinutes;
  final String durationText;
  final String reminderText;
  final String memberSince;
  final VoidCallback onEditName;
  final VoidCallback onOpenPhotoChoices;
  final ValueChanged<bool> onToggleSound;
  final ValueChanged<int> onStepDuration;
  final VoidCallback onPickReminder;
  final ValueChanged<String> onOpenShop;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    Widget avatar;
    final bundled = ProfilePhoto.instance.filePath;
    if (photo != null) {
      avatar = Image.file(photo!, fit: BoxFit.cover);
    } else if (bundled != null && bundled.startsWith('assets/')) {
      avatar = Image.asset(bundled, fit: BoxFit.cover);
    } else if (avatarUrl != null && avatarUrl!.startsWith('http')) {
      avatar = Image.network(avatarUrl!, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const IconlyIcon(Icons.person_rounded, size: 44, color: U.muted));
    } else {
      avatar = Image.asset('assets/avatars/figurine_headphones.webp', fit: BoxFit.cover);
    }

    return Scaffold(
      key: const ValueKey('ultra-profile'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: CartBag.instance,
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              UTopBar(
                title: 'Profile',
                actions: [
                  URoundIcon(
                    key: const ValueKey('ultra-settings-menu'),
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings and menu',
                    onTap: () => _push(context, const AppSettingsScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Center(
                child: GestureDetector(
                  onTap: onOpenPhotoChoices,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: const BoxDecoration(color: U.chip, shape: BoxShape.circle),
                        clipBehavior: Clip.antiAlias,
                        child: avatar,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: U.chipInk,
                            shape: BoxShape.circle,
                            border: Border.all(color: U.bg, width: 2),
                          ),
                          child: const IconlyIcon(Icons.photo_camera_outlined, size: 15, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onEditName,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uText(22, FontWeight.w700, spacing: -0.3)),
                    ),
                    const SizedBox(width: 6),
                    const IconlyIcon(Icons.edit_outlined, size: 17, color: U.muted),
                  ],
                ),
              ),
              if (memberSince.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(memberSince,
                      textAlign: TextAlign.center,
                      style: uText(13, FontWeight.w500, color: U.muted)),
                ),
              const USectionHead('Practice'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    URow(
                      icon: Icons.timer_outlined,
                      title: 'Session length',
                      subtitle: durationText,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StepBtn(icon: Icons.remove_rounded, onTap: () => onStepDuration(-1)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: groveOn ? 6 : 10),
                            child: Text('$durationMinutes min',
                                style: uText(14, FontWeight.w700, color: groveOn ? kGroveCream : U.ink)),
                          ),
                          _StepBtn(icon: Icons.add_rounded, onTap: () => onStepDuration(1)),
                        ],
                      ),
                    ),
                    URow(
                      icon: Icons.alarm_outlined,
                      title: 'Daily reminder',
                      subtitle: reminderText,
                      onTap: onPickReminder,
                    ),
                    URow(
                      icon: soundOn ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                      title: 'Sound',
                      subtitle: soundOn ? 'On' : 'Off',
                      trailing: Switch.adaptive(
                        value: soundOn,
                        activeTrackColor: U.chipInk,
                        onChanged: onToggleSound,
                      ),
                    ),
                    URow(
                      icon: Icons.checklist_rounded,
                      title: 'My routine',
                      onTap: () => _push(context, const MyRoutineScreen()),
                    ),
                    URow(
                      key: const ValueKey('profile-weather-row'),
                      icon: Icons.cloud_outlined,
                      title: 'Weather',
                      subtitle: 'Routine and words for today',
                      onTap: () => _push(context, const WeatherScreen()),
                    ),
                    URow(
                      icon: Icons.bookmark_border_rounded,
                      title: 'Saved words',
                      onTap: () => _push(context, const SavedWordsScreen()),
                    ),
                  ],
                ),
              ),
              const USectionHead('Shop'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    URow(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Cart',
                      subtitle: CartBag.instance.cartCount > 0
                          ? '${CartBag.instance.cartCount} in cart'
                          : null,
                      onTap: () => onOpenShop('Cart'),
                    ),
                    URow(
                      icon: Icons.favorite_border_rounded,
                      title: 'Wishlist',
                      subtitle: CartBag.instance.wishCount > 0
                          ? '${CartBag.instance.wishCount} saved'
                          : null,
                      onTap: () => _push(context, const WishlistPage()),
                    ),
                    URow(
                      icon: Icons.receipt_long_outlined,
                      title: 'Orders',
                      onTap: () => onOpenShop('Orders'),
                    ),
                    URow(
                      icon: Icons.workspace_premium_outlined,
                      title: 'Plans',
                      onTap: () => _push(context, const SubscriptionScreen()),
                    ),
                    URow(
                      icon: Icons.savings_outlined,
                      title: 'Earn',
                      onTap: () => _push(context, const EarningsScreen()),
                    ),
                  ],
                ),
              ),
              const USectionHead('Account'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    URow(
                      icon: Icons.logout_rounded,
                      title: 'Sign out',
                      onTap: onSignOut,
                    ),
                  ],
                ),
              ),
              const UNavGap(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: groveOn ? 28 : 32,
        height: groveOn ? 28 : 32,
        decoration: const BoxDecoration(color: U.chip, shape: BoxShape.circle),
        child: IconlyIcon(icon, size: 18, color: U.ink),
      ),
    );
  }
}
