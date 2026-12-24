/// About NowssB & Word Science — styled in the 3D-shadow botanical sage aesthetic.
library;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';

import '../admin/layout/layout_sections.dart';
import '../admin/template/editable.dart';
import '../widgets/top_picks_3d_pages.dart';
import 'store/meaning_store.dart';
import 'ultra/ultra_kit.dart';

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
      _Sage3dProseCard(
        eyebrow: 'ABOUT',
        title: 'What NowssB is',
        assetPath: 'assets/top_picks_3d/rosette_olive.png',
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
      _Sage3dProseCard(
        eyebrow: 'WORD SCIENCE',
        title: 'Why a word, said aloud',
        assetPath: 'assets/top_picks_3d/jade_lotus.png',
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

    final sections = layoutChildren(
      context,
      'about',
      science ? [sci, about] : [about, sci],
    );

    return Scaffold(
      backgroundColor: TopPicks3dPalette.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final heroHeight = (w * 0.70).clamp(245.0, 315.0);
          final heroObjSize = (w * 0.50).clamp(165.0, 225.0);
          final heroAsset = science
              ? kTopPicks3dHeroAsset
              : 'assets/top_picks_3d/jade_lotus.png';

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  height: heroHeight,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: TopPicks3dPalette.sage,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(36),
                      bottomRight: Radius.circular(36),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Overhead 3D botanical object with multi-pass directional shadow
                        Positioned(
                          top: 34,
                          right: (w * 0.04).clamp(10.0, 32.0),
                          child: Object3dShadow(
                            assetPath: heroAsset,
                            size: heroObjSize,
                            shadowOffset: const Offset(16, 22),
                            blurSigma: 18,
                            shadowOpacity: 0.44,
                            contactOffset: const Offset(7, 10),
                            contactSigma: 6,
                            contactOpacity: 0.34,
                          ),
                        ),
                        // Top bar: frosted back circle + lowercase wordmark
                        Positioned(
                          top: 8,
                          left: 16,
                          right: 18,
                          child: Row(
                            children: [
                              Semantics(
                                button: true,
                                label: 'Back',
                                child: GestureDetector(
                                  onTap: () => Navigator.of(context).maybePop(),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.22),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: const IconlyIcon(
                                      Icons.arrow_back_rounded,
                                      size: 19,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'nowssb',
                                style: uText(
                                  19,
                                  FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.96),
                                  spacing: -0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Warm-cream display title
                        Positioned(
                          left: 24,
                          right: heroObjSize * 0.62,
                          bottom: 26,
                          child: EditableLabel(
                            'economy_theme.EconomyPage',
                            science ? 'Word Science' : 'About NowssB',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: uText(
                              (w * 0.105).clamp(32.0, 44.0),
                              FontWeight.w700,
                              color: TopPicks3dPalette.cream,
                              height: 1.03,
                              spacing: -1.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(sections),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Sage3dProseCard extends StatelessWidget {
  const _Sage3dProseCard({
    required this.eyebrow,
    required this.title,
    required this.assetPath,
    required this.body,
    this.cta,
    this.onCta,
  });

  final String eyebrow;
  final String title;
  final String assetPath;
  final List<String> body;
  final String? cta;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Matte sage card inset slightly on the left so the 3D botanical overhangs
          Container(
            margin: const EdgeInsets.only(left: 18),
            padding: const EdgeInsets.fromLTRB(22, 22, 20, 22),
            decoration: BoxDecoration(
              color: TopPicks3dPalette.sage,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: TopPicks3dPalette.shadowInk.withValues(alpha: 0.16),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top row shifted right to give room to the overhanging 3D botanical
                Padding(
                  padding: const EdgeInsets.only(left: 64),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EditableLabel(
                        'about.$eyebrow',
                        eyebrow,
                        style: uText(
                          10.5,
                          FontWeight.w700,
                          color: TopPicks3dPalette.cream.withValues(alpha: 0.92),
                          spacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      EditableLabel(
                        'about.$eyebrow',
                        title,
                        style: uText(
                          21,
                          FontWeight.w700,
                          color: Colors.white,
                          spacing: -0.4,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (final p in body)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: EditableLabel(
                      'about.$eyebrow',
                      p,
                      style: uText(
                        14.2,
                        FontWeight.w400,
                        color: TopPicks3dPalette.creamSoft.withValues(alpha: 0.94),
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
                        vertical: 14,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: TopPicks3dPalette.cream,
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
                              style: uText(
                                14.5,
                                FontWeight.w700,
                                color: TopPicks3dPalette.ink,
                                spacing: -0.1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const IconlyIcon(
                            Icons.arrow_forward_rounded,
                            size: 17,
                            color: TopPicks3dPalette.ink,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Overhanging 3D botanical on the top-left edge with real directional shadow
          Positioned(
            left: -4,
            top: 10,
            child: IgnorePointer(
              child: Object3dShadow(
                assetPath: assetPath,
                size: 82,
                shadowOffset: const Offset(10, 14),
                blurSigma: 12,
                shadowOpacity: 0.42,
                contactOffset: const Offset(4, 6),
                contactSigma: 4,
                contactOpacity: 0.34,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
