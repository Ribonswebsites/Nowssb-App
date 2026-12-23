/// The intro page every store and library wears before its content.
///
/// The website has nine of these — the Word Atelier, the Meaning Store, the
/// Sound Library, the cart, the wishlist, Fashion Plus and the rest — and
/// they are all the same object: a full-bleed picture, a back arrow and a tag
/// across the top, and at the foot an eyebrow, a big two-line title, a hair
/// rule, a sentence, some stats and one Enter button. Then it slides away and
/// the page is underneath.
///
/// Written once here rather than nine times. That is not only tidiness: nine
/// hand-built copies is what the website has, and it is why fixing the
/// vignette on one of them fixed it on none of the others.
///
/// The picture is a CLIP, and whether it moves is the Fashion Plus switch —
/// off, [NwsbVideo] holds its first frame and costs nothing; on, it plays.
/// Neither case is a different widget.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../theme/tokens.dart';
import '../media/nwsb_video.dart';
import '../media/video_pool.dart';
import '../admin/template/editable.dart';

class IntroGate extends StatefulWidget {
  const IntroGate({
    super.key,
    required this.tag,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.enterLabel,
    required this.child,
    this.art,
    this.film,
    this.fullBleed = false,
    this.stats = const [],
    this.onBack,
  });

  /// The small label across the top, beside the back arrow.
  final String tag;

  final String eyebrow;

  /// Two lines, usually. Newlines are honoured.
  final String title;

  final String body;
  final List<String> stats;

  /// The page's own painting — assets/store/intro-*.webp and the rest. This
  /// is what the website puts behind these titles, and it is in the
  /// repository; it was a video frame standing in for it before.
  final String? art;

  /// A film instead, for the pages whose backdrop genuinely moves. Ignored
  /// when [art] is given.
  final String? film;
  final bool fullBleed;

  final String enterLabel;

  /// What is underneath, revealed when Enter is pressed.
  final Widget child;

  final VoidCallback? onBack;

  @override
  State<IntroGate> createState() => _IntroGateState();
}

class _IntroGateState extends State<IntroGate> {

  @override
  void initState() {
    super.initState();
    Settings.instance.addListener(_onSettings);
  }

  String? _warmedArt;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The gate is built inside the tab shell before it is looked at, so
    // decoding its painting here means it is already there when shown.
    final art = widget.art;
    if (art != null && art != _warmedArt) {
      _warmedArt = art;
      precacheImage(AssetImage(art), context, onError: (_, __) {});
    }
  }

  @override
  void dispose() {
    Settings.instance.removeListener(_onSettings);
    super.dispose();
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  void _openContent() {
    // IntroGate can live inside the tab shell's IndexedStack. Push on the
    // navigator that owns this screen so the content route is visible above
    // the shell instead of replacing the shell's root route.
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => widget.child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: _Intro(
              tag: widget.tag,
              eyebrow: widget.eyebrow,
              title: widget.title,
              body: widget.body,
              stats: widget.stats,
              art: widget.art,
              film: widget.film,
              fullBleed: widget.fullBleed,
              enterLabel: widget.enterLabel,
              onBack: widget.onBack,
              onEnter: _openContent,
            ),
        ),
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.tag,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.stats,
    required this.art,
    required this.film,
    required this.fullBleed,
    required this.enterLabel,
    required this.onEnter,
    this.onBack,
  });

  final String tag, eyebrow, title, body, enterLabel;
  final String? art;
  final String? film;
  final bool fullBleed;
  final List<String> stats;
  final VoidCallback onEnter;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    if (art != null) return _artPage(context);
    return Material(
      color: NwsbColors.deep,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF050506)),
          if (art != null)
            Positioned.fill(
              child: EditableImage.asset(
                art!,
                fit: BoxFit.contain,
                alignment: Alignment.center,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                slot: 'intro_gate.Intro',
              ),
            )
          else if (film != null)
            Positioned.fill(
              child: NwsbVideo(
                asset: film!,
                priority: ClipPriority.feature,
                autoplay: true,
                slot: 'intro_gate.Intro',
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0x99060C18),
                  Color(0xE6040912),
                ],
                stops: [0, 0.42, 0.78, 1],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onBack ?? () => Navigator.of(context).maybePop(),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0x1AFFFFFF),
                            border: Border.all(color: const Color(0x33FFFFFF)),
                          ),
                          child: const IconlyIcon(Icons.arrow_back,
                              size: 18, color: Color(0xBFFFFFFF)),
                        ),
                      ),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              letterSpacing: 2.0,
                              color: Color(0xBFFFFFFF),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 42),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  // The NavShell bottom bar overlays every tab. Keep the
                  // Enter action above it so the bar cannot intercept taps.
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 124),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!fullBleed) ...[
                        EditableLabel('intro_gate.Intro', eyebrow, style: const TextStyle(fontSize: 10, letterSpacing: 3, fontWeight: FontWeight.w700, color: NwsbColors.gold)),
                        const SizedBox(height: 12),
                        EditableLabel('intro_gate.Intro', title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w300, color: Colors.white, height: 1.05)),
                      ],
                      const SizedBox(height: 18),
                      Container(
                        width: 46,
                        height: 1,
                        color: const Color(0x59FFFFFF),
                      ),
                      const SizedBox(height: 18),
                      EditableLabel('intro_gate.Intro',
                        body,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xB3FFFFFF),
                          height: 1.6,
                        ),
                      ),
                      if (stats.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          children: [
                            for (var i = 0; i < stats.length; i++) ...[
                              if (i > 0)
                                const EditableLabel('intro_gate.Intro', '·',
                                    style: TextStyle(color: Color(0x59FFFFFF))),
                              Text(
                                stats[i],
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0x8CFFFFFF),
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                      const SizedBox(height: 28),
                      Material(
                        color: Colors.white,
                        child: InkWell(
                          onTap: onEnter,
                          child: SizedBox(
                            height: 54,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  enterLabel,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5,
                                    color: NwsbColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                const IconlyIcon(Icons.arrow_forward,
                                    size: 17, color: NwsbColors.ink),
                              ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The still is the page. No film behind it, and no cropped card.
  Widget _artPage(BuildContext context) {
    return Material(
      color: Colors.black,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: onBack ?? () => Navigator.of(context).maybePop(),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0x1AFFFFFF),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: const IconlyIcon(Icons.arrow_back, size: 18, color: Color(0xBFFFFFFF)),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10, letterSpacing: 2, color: Color(0xBFFFFFFF)),
                    ),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
          ),
          Expanded(
            child: EditableImage.asset(
              art!,
              width: double.infinity,
              fit: BoxFit.contain,
              alignment: Alignment.center,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              slot: 'intro_gate.Intro',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!fullBleed) ...[
                  EditableLabel('intro_gate.Intro', eyebrow, style: const TextStyle(fontSize: 10, letterSpacing: 3, fontWeight: FontWeight.w700, color: NwsbColors.gold)),
                  const SizedBox(height: 8),
                  EditableLabel('intro_gate.Intro', title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w300, color: Colors.white, height: 1.05)),
                  const SizedBox(height: 12),
                ],
                EditableLabel('intro_gate.Intro', body, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, color: Color(0xB3FFFFFF), height: 1.45)),
                const SizedBox(height: 16),
                Material(
                  color: Colors.white,
                  child: InkWell(
                    onTap: onEnter,
                    child: SizedBox(
                      height: 54,
                      width: double.infinity,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(enterLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: NwsbColors.ink)),
                          const SizedBox(width: 14),
                          const IconlyIcon(Icons.arrow_forward, size: 17, color: NwsbColors.ink),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
