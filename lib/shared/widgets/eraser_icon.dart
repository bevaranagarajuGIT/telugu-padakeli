import 'package:flutter/material.dart';

class EraserIcon extends StatelessWidget {
  const EraserIcon({this.size = 20, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _EraserPainter(
      IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _EraserPainter extends CustomPainter {
  const _EraserPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final outline = Path()
      ..moveTo(4, 12)
      ..lineTo(12, 4)
      ..quadraticBezierTo(13.5, 2.5, 15, 4)
      ..lineTo(21, 10)
      ..quadraticBezierTo(22.5, 11.5, 21, 13)
      ..lineTo(13, 21)
      ..lineTo(8, 21)
      ..lineTo(4, 17)
      ..quadraticBezierTo(1.5, 14.5, 4, 12)
      ..close();
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(outline, stroke);
    canvas.drawLine(const Offset(8, 8), const Offset(17, 17), stroke);
    canvas.drawLine(const Offset(13, 21), const Offset(22, 21), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EraserPainter oldDelegate) => color != oldDelegate.color;
}
