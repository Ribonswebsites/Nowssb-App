/// About NowssB (Features page merged in, Nov 2 cleanup).
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';

import '../admin/layout/layout_sections.dart';
import '../admin/template/editable.dart';
import '../features/economy/economy_theme.dart';
import '../widgets/nwsb_icon.dart';
import 'store/meaning_store.dart';

/// About NowssB, with the Word Science explainer as its own section.
class AboutNowssbScreen extends StatelessWidget {
  const AboutNowssbScreen({super.key, this.science = false});

  /// Opened from a "Word Science" link: the science section leads.
  final bool science;

  @override
  Widget build(BuildContext context) {
    const about = LSection(
      'about',
      'About',
      _ProseCard(
        eyebrow: 'ABOUT',
        icon: Icons.auto_awesome_outlined,
        title: 'What NowssB is',
        body: [
          'NowssB is a practice of words: you listen to a word in its own recorded voice, say it aloud, and sit with its meaning.',
          'The library holds the words; the store lets you keep meanings, signatures and ebooks; the plans open more of the library.',
          'Coins, coupons and gifts reward the practice itself. Coins have no cash value.',
        ],
      ),
    );
    final sci = LSection(
      'science',
      'Word Science',
      _ProseCard(
        eyebrow: 'WORD SCIENCE',
        icon: Icons.graphic_eq_rounded,
        title: 'Why a word, said aloud',
        body: const [
          'Each word is recorded so you can hear how it is meant to sound, then repeat it in your own voice.',
          'Every word carries its meaning and background, so practice and understanding go together.',
        ],
        cta: 'Open the Meaning Store',
        onCta: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const MeaningStoreScreen()),
        ),
      ),
    );
    return EconomyPage(
      title: science ? 'Word Science' : 'About NowssB',
      mark: NwsbMarks.features,
      showBalance: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: layoutChildren(
          context,
          'about',
          science ? [sci, about] : [about, sci],
        ),
      ),
    );
  }
}

class _ProseCard extends StatelessWidget {
  const _ProseCard({
    required this.eyebrow,
    required this.icon,
    required this.title,
    required this.body,
    this.cta,
    this.onCta,
  });

  final String eyebrow;
  final IconData icon;
  final String title;
  final List<String> body;
  final String? cta;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x16FFFFFF), Color(0x0AFFFFFF)],
              ),
              border: Border.all(color: const Color(0x20FFFFFF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x14FFFFFF),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0x1FFFFFFF)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconlyIcon(
                            icon,
                            size: 13,
                            color: const Color(0xCCFFFFFF),
                          ),
                          const SizedBox(width: 6),
                          EditableLabel(
                            'about.$eyebrow',
                            eyebrow,
                            style: const TextStyle(
                              color: Color(0xCCFFFFFF),
                              letterSpacing: 1.5,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                EditableLabel(
                  'about.$eyebrow',
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 12),
                for (final p in body)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: EditableLabel(
                      'about.$eyebrow',
                      p,
                      style: const TextStyle(
                        color: Color(0xC8FFFFFF),
                        fontSize: 14.5,
                        height: 1.52,
                      ),
                    ),
                  ),
                if (cta != null && onCta != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onCta,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: EditableLabel(
                              'economy_theme.GoldButton',
                              cta!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF06080D),
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const IconlyIcon(
                            Icons.arrow_forward_rounded,
                            size: 17,
                            color: Color(0xFF06080D),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
