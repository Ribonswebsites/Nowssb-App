/// Mini-player expand. A small Breath card opens first. Tapping it opens
/// the same card full-screen over the warm room.
library;

import 'package:flutter/material.dart';

import '../data/playback_session.dart';

void openBreathTile(BuildContext context) {
  final title = _title();
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, _, __) {
      return SafeArea(
        child: Center(
          child: BreathCard(
            title: title,
            width: 250,
            onListen: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BreathExpandPage(title: title),
                ),
              );
            },
          ),
        ),
      );
    },
    transitionBuilder: (_, anim, __, child) {
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(
            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
  );
}

String _title() {
  final s = PlaybackSession.instance;
  final t = (s.word?.word ?? s.title).trim();
  return t.isEmpty ? 'Breath\nAwareness' : t;
}

class BreathExpandPage extends StatelessWidget {
  const BreathExpandPage({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: const Color(0xFFC4552A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/breath_room.jpg', fit: BoxFit.cover),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 32),
                  ),
                ),
                const Spacer(),
                BreathCard(
                  title: title,
                  width: width * 0.72,
                  onListen: () {
                    PlaybackSession.instance.togglePlay();
                    Navigator.of(context).maybePop();
                  },
                ),
                const Spacer(flex: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BreathCard extends StatelessWidget {
  const BreathCard({
    super.key,
    required this.title,
    required this.width,
    required this.onListen,
  });

  final String title;
  final double width;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final h = width * 1.22;
    final lines = title.split(RegExp(r'\s+'));
    final head = lines.length > 1 ? '${lines.first}\n${lines.sublist(1).join(' ')}' : title;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -width * 0.06,
            top: h * 0.08,
            child: _Blob(
              width: width * 0.55,
              height: h * 0.78,
              color: const Color(0xFFFF4D1C),
              radius: width * 0.28,
            ),
          ),
          Positioned(
            right: -width * 0.04,
            top: h * 0.02,
            child: _Blob(
              width: width * 0.48,
              height: h * 0.7,
              color: const Color(0x66FFB089),
              radius: width * 0.24,
            ),
          ),
          Positioned(
            left: width * 0.1,
            right: width * 0.12,
            top: 0,
            bottom: h * 0.02,
            child: GestureDetector(
              onTap: onListen,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(width * 0.16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/images/breath_portrait.jpg', fit: BoxFit.cover),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x33000000)],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(width * 0.06, width * 0.07, width * 0.05, width * 0.06),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            head,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: width * 0.075,
                              fontWeight: FontWeight.w500,
                              height: 1.05,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const Spacer(),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _Bars(height: width * 0.22),
                          ),
                          const Spacer(),
                          Text(
                            '25 min',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: width * 0.04,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: width * 0.04),
                          Center(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: width * 0.07,
                                vertical: width * 0.035,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.play_arrow_rounded, size: width * 0.055, color: const Color(0xFF1C1C1E)),
                                  SizedBox(width: width * 0.01),
                                  Text(
                                    'Listen',
                                    style: TextStyle(
                                      color: const Color(0xFF1C1C1E),
                                      fontSize: width * 0.048,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.width,
    required this.height,
    required this.color,
    required this.radius,
  });
  final double width;
  final double height;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(radius),
          topRight: Radius.circular(radius * 1.4),
          bottomLeft: Radius.circular(radius * 1.2),
          bottomRight: Radius.circular(radius * 0.8),
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    const scales = [0.45, 0.7, 0.55, 1.0, 0.62];
    return SizedBox(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final s in scales) ...[
            Container(
              width: 2.2,
              height: height * s,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }
}
