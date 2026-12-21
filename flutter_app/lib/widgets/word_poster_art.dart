import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/word_posters.dart';

/// A word poster drawn live in Ribon's official styling: pure black, the
/// word three times in huge bold white capitals (Archivo Black), and a
/// silver soundwave ribbon. Used for a word that has no bundled poster.
class WordPosterArt extends StatelessWidget {
  const WordPosterArt({super.key, required this.word, this.transparentBackground = false});

  final String word;
  final bool transparentBackground;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PosterPainter(posterTextFor(word), transparentBackground: transparentBackground),
      child: const SizedBox.expand(),
    );
  }
}

class _PosterPainter extends CustomPainter {
  _PosterPainter(this.text, {this.transparentBackground = false});
  final String text;
  final bool transparentBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (s <= 0) return;
    if (!transparentBackground) {
      canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black);
    }
    canvas.save();
    // Square poster, centred, covering the box.
    final side = transparentBackground ? size.shortestSide : size.longestSide;
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    _ribbon(canvas, side);
    _text(canvas, side);
    canvas.restore();
  }

  int get _seed {
    var h = 0;
    for (var i = 0; i < text.length; i++) {
      h = (h + (i + 1) * text.codeUnitAt(i)) & 0x7fffffff;
    }
    return h;
  }

  void _ribbon(Canvas canvas, double s) {
    final rnd = math.Random(_seed);
    final cy = s * 0.66;
    final ph = [rnd.nextDouble() * math.pi * 2, rnd.nextDouble() * math.pi * 2, rnd.nextDouble() * math.pi * 2];
    final freq = 1.6 + rnd.nextDouble() * 0.6;
    final amp = s * 0.10;
    const n = 150;
    for (var i = 0; i < n; i++) {
      final t = 0.02 + 0.96 * i / (n - 1);
      final x = s * t;
      final env = 0.35 + 0.65 * math.sin(t * math.pi * freq + ph[0]).abs();
      final edge = math.min(1.0, math.min(t, 1 - t) * 6);
      final h = s * 0.20 * env * (0.45 + 0.55 * rnd.nextDouble()) * edge;
      final g = (150 * edge * (0.5 + 0.5 * rnd.nextDouble())).round().clamp(0, 255);
      canvas.drawLine(
        Offset(x, cy - h),
        Offset(x, cy + h),
        Paint()
          ..color = transparentBackground ? Color.fromARGB((g * 0.85).round().clamp(0, 255), 255, 255, 255) : Color.fromARGB(255, g, g, (g + 6).clamp(0, 255))
          ..strokeWidth = i % 3 == 0 ? 3 * s / 900 : 2 * s / 900,
      );
    }
    const lines = [(1.0, 3.2, 235), (0.75, 2.1, 170), (1.25, 1.6, 120), (0.5, 4.8, 90)];
    for (var k = 0; k < lines.length; k++) {
      final (a, w, b) = lines[k];
      final path = Path();
      for (var x = 0.0; x <= s; x += 3 * s / 900) {
        final t = x / s;
        final edge = math.pow(math.sin(t * math.pi), 0.6).toDouble();
        final y = cy +
            amp * a * math.sin(t * math.pi * 2 * freq + ph[1] + k * 0.9) * edge +
            amp * 0.35 * math.sin(t * math.pi * 2 * freq * 2.3 + ph[2]) * edge;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final paint = Paint()
        ..color = Color.fromARGB(255, b, b, (b + 8).clamp(0, 255))
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * s / 900;
      canvas.drawPath(
        path,
        Paint()
          ..color = paint.color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = paint.strokeWidth * 3
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * s / 900),
      );
      canvas.drawPath(path, paint);
    }
  }

  TextPainter _layout(double fontSize) => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'ArchivoBlack',
            fontSize: fontSize,
            color: Colors.white,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

  void _text(Canvas canvas, double s) {
    final top = s * 0.03;
    final lineH = s * 0.15;
    final gap = s * 0.012;
    final maxW = s * 0.80;
    var size = lineH * 1.4;
    var tp = _layout(size);
    while (size > 6 && (tp.width > maxW || tp.height > lineH)) {
      size -= 2;
      tp = _layout(size);
    }
    for (var i = 0; i < 3; i++) {
      final y = top + i * (lineH + gap) + (lineH - tp.height) / 2;
      final x = (s - tp.width) / 2;
      // Dark halo so the letters stay crisp over the ribbon.
      final halo = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'ArchivoBlack',
            fontSize: size,
            height: 1,
            foreground: Paint()
              ..color = Colors.black
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.012),
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (!transparentBackground) halo.paint(canvas, Offset(x, y));
      tp.paint(canvas, Offset(x, y));
    }
  }

  @override
  bool shouldRepaint(covariant _PosterPainter old) => old.text != text || old.transparentBackground != transparentBackground;
}

/// A word cover from [src]: a live-drawn poster for `word-poster:` paths,
/// otherwise the asset or http picture. Drop-in for Image.asset on covers.
class WordCoverImage extends StatelessWidget {
  const WordCoverImage(
    this.src, {
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.errorBuilder,
  });

  final String src;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    if (isLivePoster(src)) return WordPosterArt(word: livePosterWord(src));
    if (src.startsWith('http')) {
      return Image.network(src, fit: fit, alignment: alignment, errorBuilder: errorBuilder);
    }
    return Image.asset(src, fit: fit, alignment: alignment, errorBuilder: errorBuilder);
  }
}
