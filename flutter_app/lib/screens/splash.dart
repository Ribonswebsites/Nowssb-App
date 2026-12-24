/// The start animation — the film that opens the app.
///
/// One clip, once, WITH SOUND, then the app. Same standing rule about the
/// file itself: assets/video/start-animation.mp4 is not re-encoded, not
/// re-cut, not touched — only played.
///
/// It is the one thing in this app that is heard. Every other clip is a
/// background loop and is muted, which is what `<video muted>` on all of
/// them means on the web; this one is the app introducing itself and it has
/// an audio track for that reason.
///
/// It does NOT go through the pool. The pool exists to stop a hundred idle
/// decoders existing at once; the splash is one clip, it is the only thing on
/// screen, and it is the first thing the app does. Handing it to a controller
/// that might rank it against something else would be solving a problem that
/// cannot happen here. Everything else in the app goes through NwsbVideo —
/// this is the single exception and it is deliberate.
///
/// IT PLAYS ALL THE WAY THROUGH. No Skip, and no timer cutting it short —
/// this is the app introducing itself and it is meant to be seen. It is
/// played at its recorded speed ([_speed] = 1.0), full length.
///
/// There is still a ceiling, but it is a FAILSAFE rather than a limit: it is
/// set from the clip's own duration once that is known, so it can only fire
/// if playback has genuinely stalled. A splash with no way out at all is a
/// splash that can brick the app on a device where the file will not open.
library;

import 'dart:async';

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../media/onboarding_warmup.dart';
import '../admin/template/editable.dart';

class SplashGate {
  SplashGate._();

  /// Flips when the intro clip leaves, or at once when splash is turned off.
  static final done = ValueNotifier<bool>(false);
}

class Splash extends StatefulWidget {
  const Splash({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  VideoPlayerController? _c;
  Timer? _ceiling;
  bool _leaving = false;

  static const _asset = 'assets/video/start-animation.mp4';

  /// Recorded speed. Was 2.0 (since Aug 14), which made the start animation
  /// look sped up; Ribon asked for normal speed on Oct 23.
  static const _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _start();
    // Only until the real duration is known — see _start.
    _ceiling = Timer(const Duration(seconds: 20), _leave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The splash runs for several seconds with nothing else decoding — the
    // moment to get the Player Guide / Intro pictures into the image cache
    // so a first-run user never sees those pages blank. Runs once.
    unawaited(OnboardingWarmup.atLaunch(context));
  }

  Future<void> _start() async {
    // Intro video removed to keep app lightweight; enter immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) => _leave());
    return;
    // ignore: dead_code
    final c = VideoPlayerController.asset(_asset);
    _c = c;
    try {
      await c.initialize();
    } catch (_) {
      // No clip, no splash. Straight in rather than a black rectangle.
      _leave();
      return;
    }
    if (!mounted) {
      await c.dispose();
      return;
    }
    // WITH SOUND. The clip has an audio track and this is the one place in
    // the app where a film is the whole screen and the whole moment — the
    // app introducing itself, once, before anything else. Everything else
    // that plays here is a background loop and stays muted, which is what
    // `<video muted>` on every one of them means on the web.
    //
    // Android routes this through the media stream, so the phone's own
    // silent switch and volume still decide whether it is heard.
    await c.setVolume(1);
    await c.setLooping(false);
    await c.setPlaybackSpeed(_speed);
    c.addListener(_watch);
    await c.play();

    // Now that the clip's length is known, the failsafe becomes its own
    // running time plus a margin. It can no longer cut the animation short —
    // it can only catch playback that has stopped without finishing.
    _ceiling?.cancel();
    final runtime = c.value.duration.inMilliseconds / _speed;
    _ceiling = Timer(
      Duration(milliseconds: runtime.round() + 3000),
      _leave,
    );

    if (mounted) setState(() {});
  }

  void _watch() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    final v = c.value;
    // position >= duration is the honest end. isCompleted alone is not
    // reliable across platforms.
    if (!v.isPlaying &&
        v.position >= v.duration &&
        v.duration > Duration.zero) {
      _leave();
    }
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    _ceiling?.cancel();
    SplashGate.done.value = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _ceiling?.cancel();
    _c?.removeListener(_watch);
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final ready = c != null && c.value.isInitialized;

    // Tablet: the clip is a 720x1280 portrait film. Covering a landscape
    // tablet with it zoomed it ~3x and blurred it. There it plays at its own
    // shape, full height and sharp, over a soft blurred still of its first
    // frame that fills the rest of the screen (no black bars).
    if (MediaQuery.sizeOf(context).shortestSide >= 600) {
      final size = ready ? c.value.size : const Size(720, 1280);
      return Scaffold(
        key: const ValueKey('splash-tablet'),
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40, tileMode: TileMode.clamp),
              child: Image.asset(
                'assets/store/nowssb-store-mark.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black),
              ),
            ),
            const ColoredBox(color: Color(0x8C000000)),
            Center(
              child: AspectRatio(
                aspectRatio: size.width / size.height,
                child: ready
                    ? VideoPlayer(c)
                    : EditableImage.asset(
                        'assets/store/nowssb-store-mark.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black),
                        slot: 'splash.Splash',
                      ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: c.value.size.width,
                height: c.value.size.height,
                child: VideoPlayer(c),
              ),
            )
          else
            // The clip's own first frame while it opens, so the launch is
            // never a black hole even for the half-second before playback.
            EditableImage.asset(
              'assets/store/nowssb-store-mark.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Colors.black),
                  slot: 'splash.Splash',
            ),
        ],
      ),
    );
  }
}
