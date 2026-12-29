/// The Coins page's own photo backdrop, glass cards and 25 December orb.
/// Kept separate so restyling Coins never changes another page.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../screens/ultra/ultra_nav.dart' show OrbLoopVideo;
import '../../theme/grove.dart';
import '../../widgets/nowssb_icon.dart';

Color get coinsText => groveOn ? kGroveInk : Colors.white;
Color get coinsSubtext =>
    groveOn ? const Color(0xFF29483A) : const Color(0xFFF0F6FA);
Color get coinsLine =>
    groveOn ? const Color(0x335F8D6A) : const Color(0x4DFFFFFF);
Color get coinsFill =>
    groveOn ? const Color(0x8CFFFFFF) : const Color(0x24FFFFFF);

abstract final class CoinsPhotos {
  static const ocean = 'assets/store_bg/store-mood-04.jpg';
  static const forest = 'assets/store_bg/store-mood-02.jpg';
  static const leaves = 'assets/store_bg/store-mood-09.jpg';
  static const sunrise = 'assets/store_bg/store-mood-01.jpg';
  static const pink = 'assets/store_bg/store-mood-03.jpg';
  static const orange = 'assets/store_bg/store-mood-05.jpg';
  static const blue = 'assets/store_bg/store-mood-08.jpg';
  static const red = 'assets/store_bg/store-mood-11.jpg';
  static const sunlit = 'assets/notes/notes_sunlit_reflection.jpg';
  static const breath = 'assets/notes/notes_warm_lean.jpg';
  static const room = 'assets/images/breath_room.jpg';
  static const emerald = 'assets/images/earn_emerald_hero.jpg';
  static const amber = 'assets/images/earn_amber_hero.jpg';
  static const dusk = 'assets/notes/notes_dusk_horizon.jpg';
  static const mist = 'assets/notes/notes_mist_glass.jpg';
}

class CoinsPage extends StatelessWidget {
  const CoinsPage({super.key, required this.header, required this.child});
  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: groveOn ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Theme(
        data: base.copyWith(
          brightness: groveOn ? Brightness.light : Brightness.dark,
          textTheme: base.textTheme.apply(
            bodyColor: coinsText,
            displayColor: coinsText,
          ),
        ),
        child: Scaffold(
          backgroundColor:
              groveOn ? const Color(0xFFF7F6F2) : const Color(0xFF052D43),
          body: Stack(
            children: [
              if (groveOn) ...[
                const Positioned.fill(child: SculptTreeBackdrop()),
                const Positioned.fill(child: GroveCornerFoliage()),
              ] else
                const Positioned.fill(child: _CoinsBackdrop()),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                      child: header,
                    ),
                    Expanded(child: child),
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

class _CoinsBackdrop extends StatelessWidget {
  const _CoinsBackdrop();

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(
                scale: 1.15,
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(
                      sigmaX: 2.5, sigmaY: 2.5, tileMode: TileMode.clamp),
                  child: Image.asset(CoinsPhotos.ocean,
                      fit: BoxFit.cover, cacheWidth: 1000),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xA6053048),
                      Color(0x66074650),
                      Color(0xA6082948)
                    ],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.95, -0.45),
                    radius: 1.05,
                    colors: [Color(0xAA087F83), Color(0x00087F83)],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(1.0, 0.35),
                    radius: 0.95,
                    colors: [Color(0xA0A34736), Color(0x00A34736)],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.7, 1.0),
                    radius: 0.85,
                    colors: [Color(0x990E5C9A), Color(0x000E5C9A)],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// The original 25 December copper orb, using the same loop as the Player.
class CoinsOrb extends StatelessWidget {
  const CoinsOrb({super.key = const ValueKey('coins-orb'), required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color:
                  groveOn ? const Color(0x553E684C) : const Color(0x6637D5D0),
              blurRadius: size * 0.30,
              spreadRadius: size * 0.015,
            ),
          ],
        ),
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xB3FFFFFF), width: 1),
        ),
        child: ClipOval(
          child: Transform.scale(
            scale: 1.04,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/player/sotto_listening_orb_still.jpg',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                ),
                if (!still)
                  const OrbLoopVideo(
                      asset: 'assets/player/sotto_listening_orb_loop.mp4'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CoinsGlass extends StatelessWidget {
  const CoinsGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 8),
    this.photo,
    this.radius = 28,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final String? photo;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            foregroundDecoration: BoxDecoration(
              borderRadius: r,
              border: Border.all(color: const Color(0xD9FFFFFF), width: 1),
            ),
            child: Stack(
              children: [
                if (photo != null)
                  Positioned.fill(
                    child: Opacity(
                      opacity: groveOn ? 0.45 : 0.85,
                      child: ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                            sigmaX: 2.5, sigmaY: 2.5, tileMode: TileMode.clamp),
                        child: Image.asset(photo!,
                            fit: BoxFit.cover, cacheWidth: 800),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: r,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: groveOn
                            ? const [
                                Color(0xCCF7FAF0),
                                Color(0xBFE3F0DF),
                                Color(0xCCD5E8D4)
                              ]
                            : const [
                                Color(0x880B4458),
                                Color(0xA6073544),
                                Color(0xB307304D)
                              ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: r,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF)],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.zero,
                  child: SizedBox(
                    width: double.infinity,
                    child: Padding(padding: padding, child: child),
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

class CoinsPane extends StatelessWidget {
  const CoinsPane({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.child,
    this.icon = 'coin',
    this.photo,
    this.padding = const EdgeInsets.fromLTRB(14, 16, 14, 14),
  });

  final String eyebrow;
  final String title;
  final Widget child;
  final String icon;
  final String? photo;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CoinsGlass(
        padding: padding,
        photo: photo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(
                  right: padding.right == 0 ? 14 : 0, bottom: 14),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    clipBehavior: Clip.antiAlias,
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: const Color(0xCCFFFFFF)),
                    ),
                    decoration:
                        BoxDecoration(borderRadius: BorderRadius.circular(17)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(photo ?? CoinsPhotos.ocean,
                            fit: BoxFit.cover, cacheWidth: 200),
                        const ColoredBox(color: Color(0x59031F2B)),
                        Center(
                            child: NowssbIcon(icon,
                                size: 23, color: Colors.white)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(eyebrow,
                            style: TextStyle(
                                color: coinsSubtext,
                                fontSize: 13,
                                height: 1.3)),
                        Text(title,
                            style: TextStyle(
                                color: coinsText,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                height: 1.25)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            child,
          ],
        ),
      );
}

class CoinsPhoto extends StatelessWidget {
  const CoinsPhoto(
      {super.key,
      required this.image,
      required this.width,
      required this.height,
      this.radius = 18,
      this.alignment = Alignment.center});
  final String image;
  final double width;
  final double height;
  final double radius;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: const [
            BoxShadow(
                color: Color(0x40001826), blurRadius: 18, offset: Offset(0, 10))
          ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: const Color(0xE6FFFFFF), width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.asset(image,
              fit: BoxFit.cover, alignment: alignment, cacheWidth: 500),
        ),
      );
}

/// Orb in front of two tilted photographs, for the signed-out composition.
class CoinsHeroScene extends StatelessWidget {
  const CoinsHeroScene({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          final orb = height * 0.80;
          final pw = (w * 0.34).clamp(70.0, 150.0);
          final ph = height * 0.66;
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: w / 2 - pw * 1.43,
                top: height * 0.12,
                child: Transform.rotate(
                  angle: -0.16,
                  child: CoinsPhoto(
                      image: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.orange,
                      width: pw,
                      height: ph,
                      radius: 24),
                ),
              ),
              Positioned(
                right: w / 2 - pw * 1.43,
                top: height * 0.25,
                child: Transform.rotate(
                  angle: 0.15,
                  child: CoinsPhoto(
                      image: groveOn ? CoinsPhotos.emerald : CoinsPhotos.pink,
                      width: pw,
                      height: ph,
                      radius: 24),
                ),
              ),
              CoinsOrb(size: orb),
            ],
          );
        }),
      ),
    );
  }
}
