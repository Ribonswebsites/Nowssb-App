/// Ultra Simple bottom bar: five moving orbs in one milky glass wrapper.
/// Same five destinations. Labels stay so the bar can still be tapped by name.
library;

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nwsb_icon.dart';
import 'package:video_player/video_player.dart';

import '../../data/app_haptics.dart';
import 'ultra_kit.dart';

class UltraNavBar extends StatelessWidget {
  const UltraNavBar({
    super.key,
    required this.slots,
    required this.activeOf,
    required this.labelOf,
    required this.onTap,
  });

  final List<String> slots;
  final bool Function(String slot) activeOf;
  final String Function(String slot) labelOf;
  final void Function(String slot) onTap;

  static IconData iconFor(String slot, bool active) => switch (slot) {
        'connect' || 'home' => active ? Icons.home_rounded : Icons.home_outlined,
        'practice' => Icons.graphic_eq_rounded,
        'library' => active ? Icons.grid_view_rounded : Icons.grid_view_outlined,
        'store' => active ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
        'profile' => active ? Icons.person_rounded : Icons.person_outline_rounded,
        _ => Icons.circle_outlined,
      };

  static (String still, String loop, String mark) look(String slot) => switch (slot) {
        'practice' => (
            'assets/player_entry/orb_clarity.png',
            'assets/player_entry/orb_clarity_loop.mp4',
            NwsbMarks.sound,
          ),
        'library' => (
            'assets/player_entry/orb_evening.png',
            'assets/player_entry/orb_evening_loop.mp4',
            NwsbMarks.features,
          ),
        'store' => (
            'assets/images/earn_orb_amber.jpg',
            'assets/player_entry/orb_amber_core_loop.mp4',
            NwsbMarks.bag,
          ),
        'profile' => (
            'assets/player/sotto_listening_orb_still.jpg',
            'assets/player/sotto_listening_orb_loop.mp4',
            NwsbMarks.user,
          ),
        _ => (
            'assets/player_entry/orb_calm.png',
            'assets/player_entry/orb_calm_loop.mp4',
            NwsbMarks.house,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      key: const ValueKey('ultra-nav'),
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottom > 0 ? bottom : 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(36),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(36),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.78),
                  Colors.white.withValues(alpha: 0.52),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1.1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                for (final slot in slots)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        AppHaptics.selection();
                        onTap(slot);
                      },
                      child: Builder(builder: (context) {
                        final active = activeOf(slot);
                        final look = UltraNavBar.look(slot);
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.06 : 1,
                              duration: const Duration(milliseconds: 180),
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: active ? Colors.white : Colors.white.withValues(alpha: 0.45),
                                    width: active ? 2 : 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: active ? 0.18 : 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        look.$1,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE6E6EE)),
                                      ),
                                      OrbLoopVideo(asset: look.$2),
                                      Center(
                                        child: NwsbIcon(look.$3, size: 16, color: Colors.white, strokeWidth: 1.7),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              labelOf(slot),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uText(
                                10,
                                active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? U.ink : const Color(0xFF6E6E78),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The same muted loop the player orbs use. Still image stays underneath
/// until a frame exists, and widget tests never start a decoder.
class OrbLoopVideo extends StatefulWidget {
  const OrbLoopVideo({super.key, required this.asset});

  final String asset;

  @override
  State<OrbLoopVideo> createState() => _OrbLoopVideoState();
}

class _OrbLoopVideoState extends State<OrbLoopVideo> {
  VideoPlayerController? _controller;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    final inTest = WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');
    if (!inTest) unawaited(_init());
  }

  Future<void> _init() async {
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.asset(
        widget.asset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _ready = true;
      });
    } catch (_) {
      try {
        await c?.dispose();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    if (c != null) unawaited(c.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (!_ready || c == null || !c.value.isInitialized) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: c.value.size.width,
        height: c.value.size.height,
        child: VideoPlayer(c),
      ),
    );
  }
}
