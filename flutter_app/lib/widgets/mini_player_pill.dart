/// Floating mini-player shown above the bottom nav while a session is
/// minimized. Black rounded rectangle inside a glass wrapper — not a pill.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';

import '../data/playback_session.dart';
import '../data/word_art.dart';
import 'app_thinking_loader.dart';
import '../admin/template/editable.dart';
import '../data/word_posters.dart';
import 'word_poster_art.dart';

const _storeMark = 'assets/store/nowssb-bag-headphones.webp';

class MiniPlayerPill extends StatelessWidget {
  const MiniPlayerPill({
    super.key,
    required this.onOpen,
    this.onPlayPause,
    this.onDismiss,
    this.showLoader = true,
  });

  final VoidCallback onOpen;
  final VoidCallback? onPlayPause;
  final VoidCallback? onDismiss;

  /// The composing orb. Hidden when the Normal/NowssB switch shares the
  /// row, so the word and "Paused · NowssB" are not clipped.
  final bool showLoader;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        PlaybackSession.instance,
        WordArt.instance,
      ]),
      builder: (context, _) {
        final session = PlaybackSession.instance;
        if (!session.showPill) return const SizedBox.shrink();
        final playingWord = session.word?.word;
        // The mini player shows the playing word's poster (Ribon, Dec 18).
        final art = playingWord == null
            ? session.artwork
            : wordPosterPath(playingWord);
        final title = playingWord ?? session.title;
        return Material(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: onOpen,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0x33101014),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0x33FFFFFF)),
                  ),
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                    decoration: BoxDecoration(
                      color: const Color(0xF00C0C0E),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 46,
                          height: 46,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: isLivePoster(art)
                                    ? WordPosterArt(word: livePosterWord(art))
                                    : art.isEmpty
                                    ? const ColoredBox(color: Color(0xFF222228))
                                    : art.startsWith('http')
                                        ? EditableImage.network(
                                            art,
                                            fit: BoxFit.cover,
                                            word: playingWord,
                                            errorBuilder: (_, __, ___) =>
                                                const ColoredBox(
                                              color: Color(0xFF222228),
                                            ),
                                            slot: 'mini_player_pill.MiniPlayerPill',
                                          )
                                        : EditableImage.asset(
                                            art,
                                            fit: BoxFit.cover,
                                            word: playingWord,
                                            errorBuilder: (_, __, ___) =>
                                                const ColoredBox(
                                              color: Color(0xFF222228),
                                            ),
                                            slot: 'mini_player_pill.MiniPlayerPill',
                                          ),
                              ),
                              Positioned(
                                right: 2,
                                bottom: 2,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: EditableImage.asset(
                                    _storeMark,
                                    width: 14,
                                    height: 14,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink(),
                                        slot: 'mini_player_pill.MiniPlayerPill',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 1,
                          height: 24,
                          color: const Color(0x55FFFFFF),
                        ),
                        if (showLoader) ...[
                          const SizedBox(width: 8),
                          const AppThinkingLoader(
                            size: 28,
                            state: OrbState.composing,
                            circlePad: 6,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              EditableLabel('mini_player_pill.MiniPlayerPill',
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFF5F5F7),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                session.playing
                                    ? 'Playing · NowssB'
                                    : 'Paused · NowssB',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _WhiteCircleBtn(
                          icon: session.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          onTap: onPlayPause ??
                              () => PlaybackSession.instance.togglePlay(),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 1,
                          height: 18,
                          color: const Color(0x55FFFFFF),
                        ),
                        const SizedBox(width: 6),
                        _WhiteCircleBtn(
                          icon: Icons.close_rounded,
                          size: 16,
                          onTap: onDismiss ??
                              () => PlaybackSession.instance.dismiss(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WhiteCircleBtn extends StatelessWidget {
  const _WhiteCircleBtn({
    required this.icon,
    required this.onTap,
    this.size = 20,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: IconlyIcon(icon, color: const Color(0xFF0A0A0C), size: size),
      ),
    );
  }
}
