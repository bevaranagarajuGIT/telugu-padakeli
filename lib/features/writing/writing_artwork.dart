import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../widgets/premium_telugu_text.dart';

class WritingArtwork extends StatelessWidget {
  const WritingArtwork({
    this.letter = 'అ',
    this.color = AppColors.actionBlue,
    super.key,
  });

  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _WritingArtworkPainter(letter: letter, color: color),
      child: const SizedBox.expand(),
    ),
  );
}

class _WritingArtworkPainter extends CustomPainter {
  const _WritingArtworkPainter({required this.letter, required this.color});

  final String letter;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 250, size.height / 104);
    canvas
      ..save()
      ..translate((size.width - 250 * scale) / 2, 0)
      ..scale(scale)
      ..save()
      ..translate(120, 52)
      ..rotate(-0.10);
    final paper = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-55, -45, 110, 90),
      const Radius.circular(9),
    );
    canvas
      ..drawShadow(
        Path()..addRRect(paper),
        AppColors.navy.withValues(alpha: 0.22),
        5,
        false,
      )
      ..drawRRect(paper, Paint()..color = Colors.white)
      ..drawRRect(
        paper,
        Paint()
          ..color = const Color(0xFFBCD9DF)
          ..style = PaintingStyle.stroke,
      );
    final ruling = Paint()
      ..color = const Color(0xFFD8E8F6)
      ..strokeWidth = 1;
    for (final y in [-22.0, 0.0, 22.0]) {
      canvas.drawLine(Offset(-43, y), Offset(43, y), ruling);
    }
    final text = TextPainter(
      text: TextSpan(
        text: letter,
        style: TextStyle(
          fontFamily: PremiumTeluguText.fontFamily,
          fontSize: 61,
          height: 1.2,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final fit = math.min(1.0, math.min(94 / text.width, 76 / text.height));
    canvas
      ..save()
      ..scale(fit);
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();
    text.dispose();
    canvas
      ..restore()
      ..save()
      ..translate(190, 18)
      ..rotate(0.52)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -7, 12, 72),
          const Radius.circular(3),
        ),
        Paint()..color = AppColors.gold,
      )
      ..drawRect(
        const Rect.fromLTWH(1, 0, 3, 64),
        Paint()..color = AppColors.orange,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -8, 12, 10),
          const Radius.circular(3),
        ),
        Paint()..color = AppColors.purple,
      )
      ..drawPath(
        Path()
          ..moveTo(-6, 65)
          ..lineTo(6, 65)
          ..lineTo(0, 80)
          ..close(),
        Paint()..color = const Color(0xFFE9BD8C),
      )
      ..drawPath(
        Path()
          ..moveTo(-2, 75)
          ..lineTo(2, 75)
          ..lineTo(0, 80)
          ..close(),
        Paint()..color = AppColors.navy,
      )
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_WritingArtworkPainter oldDelegate) =>
      letter != oldDelegate.letter || color != oldDelegate.color;
}
