import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'culture_content.dart';

/// Original calendar-and-leaf illustration; no reference-app assets are used.
class CultureArtwork extends StatelessWidget {
  const CultureArtwork({this.topic = CultureTopic.months, super.key});

  final CultureTopic topic;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: AspectRatio(
        aspectRatio: 1.25,
        child: CustomPaint(painter: _CalendarPainter(topic)),
      ),
    ),
  );
}

class CultureHomeArtwork extends StatelessWidget {
  const CultureHomeArtwork({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Center(
      child: AspectRatio(
        aspectRatio: 1.8,
        child: CustomPaint(painter: _CultureEmblemPainter()),
      ),
    ),
  );
}

class _CultureEmblemPainter extends CustomPainter {
  const _CultureEmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 216, size.height / 120);
    canvas.save();
    canvas.translate(
      (size.width - 216 * scale) / 2,
      (size.height - 120 * scale) / 2,
    );
    canvas.scale(scale);
    final stroke = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = AppColors.gold;
    canvas.drawPath(
      Path()
        ..moveTo(12, 6)
        ..quadraticBezierTo(108, 28, 204, 6),
      stroke,
    );
    for (final (x, y, angle) in [
      (28.0, 9.0, -0.28),
      (68.0, 15.0, -0.14),
      (108.0, 17.0, 0.0),
      (148.0, 15.0, 0.14),
      (188.0, 9.0, 0.28),
    ]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final leaf = Path()
        ..moveTo(0, 0)
        ..cubicTo(-14, 6, -12, 23, 0, 32)
        ..cubicTo(12, 23, 14, 6, 0, 0);
      canvas.drawShadow(leaf, AppColors.navy.withValues(alpha: 0.25), 2, false);
      canvas.drawPath(
        leaf,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFB5F751), AppColors.teal, Color(0xFF007E60)],
          ).createShader(const Rect.fromLTWH(-12, 0, 24, 32)),
      );
      canvas.drawLine(
        const Offset(-1, 5),
        const Offset(0, 26),
        stroke
          ..color = const Color(0xFFD9FF95)
          ..strokeWidth = 1.2,
      );
      canvas.restore();
    }
    for (final (x, y) in [
      (12.0, 6.0),
      (48.0, 13.0),
      (88.0, 17.0),
      (128.0, 17.0),
      (168.0, 13.0),
      (204.0, 6.0),
    ]) {
      for (var petal = 0; petal < 6; petal++) {
        final angle = petal * math.pi / 3;
        canvas.drawCircle(
          Offset(x + math.cos(angle) * 3, y + math.sin(angle) * 3),
          3.2,
          fill..color = petal.isEven ? AppColors.gold : AppColors.orange,
        );
      }
      canvas.drawCircle(Offset(x, y), 2.2, fill..color = AppColors.deepOrange);
    }

    canvas.save();
    canvas.translate(108, 79);
    final petal = Path()
      ..moveTo(0, -6)
      ..quadraticBezierTo(-19, -25, 0, -38)
      ..quadraticBezierTo(19, -25, 0, -6)
      ..close();
    for (var turn = 0; turn < 8; turn++) {
      final colors = turn.isEven
          ? [AppColors.gold, AppColors.orange]
          : [const Color(0xFFFF93BD), AppColors.pink];
      canvas.drawPath(
        petal,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ).createShader(const Rect.fromLTWH(-19, -38, 38, 32)),
      );
      canvas.drawPath(
        petal,
        stroke
          ..color = const Color(0xFFFFEDA5)
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(const Offset(13, -32), 1.7, fill..color = Colors.white);
      canvas.rotate(math.pi / 4);
    }
    canvas.save();
    canvas.rotate(math.pi / 8);
    canvas.scale(0.58);
    for (var turn = 0; turn < 8; turn++) {
      canvas.drawPath(
        petal,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8BF8E2), AppColors.teal, AppColors.deepBlue],
          ).createShader(const Rect.fromLTWH(-19, -38, 38, 32)),
      );
      canvas.drawPath(
        petal,
        stroke
          ..color = const Color(0xFFD8FFF7)
          ..strokeWidth = 1.5,
      );
      canvas.rotate(math.pi / 4);
    }
    canvas.restore();
    canvas.drawCircle(
      Offset.zero,
      10,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3A3), AppColors.gold, AppColors.orange],
        ).createShader(const Rect.fromLTWH(-10, -10, 20, 20)),
    );
    canvas.drawCircle(Offset.zero, 4.5, fill..color = AppColors.pink);
    canvas.drawCircle(const Offset(-1.5, -2), 1.5, fill..color = Colors.white);
    canvas.restore();

    for (final x in [36.0, 180.0]) {
      canvas.save();
      canvas.translate(x, 90);
      canvas.drawOval(
        const Rect.fromLTWH(-17, 19, 34, 5),
        fill..color = AppColors.navy.withValues(alpha: 0.2),
      );
      final flame = Path()
        ..moveTo(0, -7)
        ..cubicTo(-15, -12, -9, -23, 2, -34)
        ..cubicTo(0, -23, 15, -15, 0, -7);
      canvas.drawPath(
        flame,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF4B0), AppColors.gold, AppColors.orange],
          ).createShader(const Rect.fromLTWH(-12, -34, 24, 27)),
      );
      canvas.drawOval(
        const Rect.fromLTWH(-3, -18, 6, 10),
        fill..color = const Color(0xFFFFFBE6),
      );
      final bowl = Path()
        ..moveTo(-20, 0)
        ..cubicTo(-17, 25, 17, 25, 20, 0)
        ..close();
      canvas.drawPath(
        bowl,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.orange, AppColors.pink, Color(0xFFB51C5A)],
          ).createShader(const Rect.fromLTWH(-20, 0, 40, 20)),
      );
      canvas.drawOval(
        const Rect.fromLTWH(-20, -5, 40, 10),
        fill..color = AppColors.deepOrange,
      );
      canvas.drawOval(
        const Rect.fromLTWH(-20, -5, 40, 10),
        stroke
          ..color = const Color(0xFFFFE582)
          ..strokeWidth = 2,
      );
      canvas.drawArc(
        const Rect.fromLTWH(-12, 0, 24, 13),
        0.3,
        math.pi - 0.6,
        false,
        stroke,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CultureEmblemPainter oldDelegate) => false;
}

class _CalendarPainter extends CustomPainter {
  const _CalendarPainter(this.topic);

  final CultureTopic topic;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 180, size.height / 144);
    final paint = Paint()..isAntiAlias = true;
    void circle(Offset center, double radius, Color color) {
      canvas.drawCircle(center, radius, paint..color = color);
    }

    void line(Offset start, Offset end, Color color, double width) {
      canvas.drawLine(
        start,
        end,
        paint
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
      paint.style = PaintingStyle.fill;
    }

    circle(const Offset(91, 77), 62, const Color(0xFFFFEDAA));
    final page = RRect.fromRectAndRadius(
      const Rect.fromLTWH(35, 29, 108, 99),
      const Radius.circular(15),
    );
    canvas.drawRRect(
      page.shift(const Offset(0, 5)),
      paint..color = AppColors.navy.withValues(alpha: 0.13),
    );
    canvas.drawRRect(page, paint..color = Colors.white);
    canvas.save();
    canvas.clipRRect(page);
    canvas.drawRect(
      const Rect.fromLTWH(35, 29, 108, 27),
      paint..color = AppColors.actionBlue,
    );
    canvas.restore();
    for (final x in [59.0, 118.0]) {
      line(Offset(x, 21), Offset(x, 36), AppColors.navy, 6);
      circle(Offset(x, 38), 3, AppColors.gold);
    }
    if (topic == CultureTopic.weekdays) {
      for (var i = 0; i < 8; i++) {
        final angle = math.pi * i / 4;
        line(
          Offset(89 + math.cos(angle) * 25, 88 + math.sin(angle) * 25),
          Offset(89 + math.cos(angle) * 31, 88 + math.sin(angle) * 31),
          AppColors.orange,
          3,
        );
      }
      circle(const Offset(89, 88), 17, AppColors.gold);
    } else if (topic == CultureTopic.months) {
      circle(const Offset(88, 88), 24, AppColors.purple);
      circle(const Offset(100, 79), 22, Colors.white);
      circle(const Offset(114, 100), 4, AppColors.gold);
      circle(const Offset(61, 75), 3, AppColors.gold);
    } else {
      line(const Offset(88, 112), const Offset(88, 74), AppColors.deepBlue, 4);
      canvas.drawOval(
        const Rect.fromLTWH(62, 69, 26, 17),
        paint..color = AppColors.teal,
      );
      canvas.drawOval(
        const Rect.fromLTWH(89, 84, 26, 17),
        paint..color = AppColors.teal,
      );
      circle(const Offset(89, 71), 8, AppColors.pink);
      circle(const Offset(89, 71), 3, AppColors.gold);
    }
    line(const Offset(136, 124), const Offset(155, 97), AppColors.navy, 3);
    canvas.drawOval(
      const Rect.fromLTWH(139, 103, 27, 12),
      paint..color = AppColors.teal,
    );
    canvas.drawOval(
      const Rect.fromLTWH(126, 112, 23, 12),
      paint..color = AppColors.teal,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CalendarPainter oldDelegate) =>
      oldDelegate.topic != topic;
}
