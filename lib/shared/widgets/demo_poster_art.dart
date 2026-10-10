// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Original vector illustrations for the three fictional bundled demo stories.
/// No remote artwork, actor likenesses, or commercial-brand assets are used.
class DemoPosterArt extends StatelessWidget {
  const DemoPosterArt({super.key, required this.story});
  final String story;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _PosterPainter(story));
}

class _PosterPainter extends CustomPainter {
  const _PosterPainter(this.story);
  final String story;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final clock = story == 'clock';
    final letters = story == 'letters';
    final accent = clock
        ? const Color(0xFFB69DEF)
        : letters
            ? const Color(0xFF8BCED0)
            : const Color(0xFFF1C786);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: clock
                      ? [const Color(0xFF2E2744), const Color(0xFF090F1D)]
                      : letters
                          ? [const Color(0xFF163C48), const Color(0xFF0D1624)]
                          : [const Color(0xFF534234), const Color(0xFF101A2A)],)
              .createShader(rect),);
    canvas.save();
    canvas.scale(size.width / 300, size.height / 440);
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        accent.withValues(alpha: .3),
        accent.withValues(alpha: 0),
      ],).createShader(const Rect.fromLTWH(40, 10, 290, 290));
    canvas.drawCircle(const Offset(185, 145), 145, glow);
    for (var i = 0; i < 45; i++) {
      final x = (i * 47 % 293).toDouble(), y = (i * 37 % 245).toDouble();
      canvas.drawCircle(Offset(x, y), i % 7 == 0 ? 1.2 : .6,
          Paint()..color = accent.withValues(alpha: .35),);
    }
    // Layered imaginary city silhouettes and warm window lights.
    for (var layer = 0; layer < 3; layer++) {
      for (var i = 0; i < 9; i++) {
        final x = i * 39.0 - 25 + layer * 9;
        final top = 270.0 + layer * 31 - (i * 29 % 85);
        final paint = Paint()
          ..color = Color.lerp(
              const Color(0xFF354353), const Color(0xFF09101A), layer / 2,)!;
        canvas.drawRect(Rect.fromLTWH(x, top, 34, 440 - top), paint);
        final roof = Path()
          ..moveTo(x - 3, top)
          ..lineTo(x + 17, top - 17)
          ..lineTo(x + 37, top)
          ..close();
        canvas.drawPath(roof, paint);
        for (var j = 0; j < 4; j++) {
          canvas.drawRect(
              Rect.fromLTWH(x + 8, top + 18 + j * 25, 3, 6),
              Paint()
                ..color = accent.withValues(alpha: .12 + ((i + j) % 3) * .07),);
        }
      }
    }
    final stroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    if (clock) {
      canvas.drawCircle(const Offset(150, 140), 77, stroke);
      canvas.drawCircle(const Offset(150, 140), 70,
          stroke..color = accent.withValues(alpha: .4),);
      stroke.color = accent;
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        canvas.drawLine(Offset(150 + math.sin(a) * 61, 140 + math.cos(a) * 61),
            Offset(150 + math.sin(a) * 66, 140 + math.cos(a) * 66), stroke,);
      }
      canvas.drawLine(const Offset(150, 140), const Offset(130, 101),
          stroke..strokeWidth = 3,);
      canvas.drawLine(const Offset(150, 140), const Offset(191, 130), stroke);
      canvas.drawCircle(const Offset(150, 140), 4, Paint()..color = accent);
    } else if (letters) {
      for (var i = 0; i < 3; i++) {
        canvas.save();
        canvas.translate(90 + i * 35, 100 + i * 24);
        canvas.rotate((i - 1) * .18);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(0, 0, 105, 70), const Radius.circular(3),),
            Paint()
              ..color =
                  Color.lerp(const Color(0xFF294251), accent, .38 + i * .15)!,);
        canvas.drawPath(
            Path()
              ..moveTo(0, 0)
              ..lineTo(52, 40)
              ..lineTo(105, 0),
            stroke,);
        canvas.restore();
      }
    } else {
      canvas.drawLine(const Offset(165, 0), const Offset(165, 93),
          stroke..color = accent.withValues(alpha: .5),);
      canvas.drawPath(
          Path()
            ..moveTo(143, 105)
            ..quadraticBezierTo(165, 72, 187, 105),
          stroke,);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(132, 104, 66, 83), const Radius.circular(5),),
          Paint()..color = const Color(0xFF111C29),);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(143, 115, 44, 61), const Radius.circular(15),),
          Paint()
            ..shader = const LinearGradient(
                    colors: [Color(0xFFFFE6AD), Color(0xFFB88549)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,)
                .createShader(const Rect.fromLTWH(143, 115, 44, 61)),);
      canvas.drawLine(
          const Offset(165, 106),
          const Offset(165, 185),
          stroke
            ..color = const Color(0xFF122032)
            ..strokeWidth = 4,);
      canvas.drawRect(const Rect.fromLTWH(127, 187, 76, 7),
          Paint()..color = const Color(0xFF111C29),);
    }
    // A quiet foreground arch gives the illustration depth.
    canvas.drawPath(
        Path()
          ..moveTo(0, 440)
          ..lineTo(0, 342)
          ..quadraticBezierTo(150, 270, 300, 342)
          ..lineTo(300, 440)
          ..close(),
        Paint()..color = const Color(0xFF080D15).withValues(alpha: .5),);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PosterPainter oldDelegate) => oldDelegate.story != story;
}
