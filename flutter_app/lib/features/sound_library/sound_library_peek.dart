/// Peeking first-sound card: tap or drag up to open the Sound library page.
library;

import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../screens/sound_library.dart';
import 'sound_library_look.dart';
import 'sound_library_preview.dart';

void openSoundLibraryPage(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => const SoundLibraryScreen(),
    ),
  );
}

class SoundLibraryPeekCard extends StatelessWidget {
  const SoundLibraryPeekCard({super.key, this.onOpen});

  final VoidCallback? onOpen;

  void _open(BuildContext context) {
    if (onOpen != null) {
      onOpen!();
      return;
    }
    openSoundLibraryPage(context);
  }

  @override
  Widget build(BuildContext context) {
    final words = ContentStore.instance.library;
    final word = words.isEmpty ? null : words.first;
    final title = word?.word ?? 'Sound Library';
    final line = word == null
        ? 'Open the library'
        : (word.meaning.isEmpty ? 'First sound' : word.meaning);
    final duration = word == null ? '00:00' : soundClock(soundDurationSeconds(word));

    return GestureDetector(
      key: const ValueKey('sound-library-peek'),
      onTap: () => _open(context),
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -120) _open(context);
      },
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: SizedBox(
          height: 92,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const SoundArt(asset: SoundLibraryAssets.silhouette),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x33000000), Color(0xCC120C09)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: soundText(size: 20, weight: FontWeight.w300),
                          ),
                        ),
                        Text('···', style: soundText(size: 16, color: SoundLook.mute)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: soundText(size: 12, color: SoundLook.mute),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Text(duration, style: soundText(size: 11, color: SoundLook.mute)),
                        const Spacer(),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0x33FFFFFF),
                            border: Border.all(color: const Color(0x55FFFFFF)),
                          ),
                          child: const Icon(Icons.play_arrow_rounded,
                              color: SoundLook.white, size: 18),
                        ),
                        const Spacer(),
                        Text('Library', style: soundText(size: 11, color: SoundLook.mute)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
