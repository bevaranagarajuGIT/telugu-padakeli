import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../widgets/premium_telugu_text.dart';
import 'writing_session.dart';

class WritingCanvas extends StatefulWidget {
  const WritingCanvas({
    required this.session,
    required this.letter,
    required this.showReference,
    this.enabled = true,
    this.semanticsLabel,
    super.key,
  });

  final WritingSession session;
  final String letter;
  final bool showReference;
  final bool enabled;
  final String? semanticsLabel;

  @override
  State<WritingCanvas> createState() => _WritingCanvasState();
}

class _WritingCanvasState extends State<WritingCanvas> {
  int? _pointer;

  @override
  void didUpdateWidget(WritingCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session ||
        (oldWidget.enabled && !widget.enabled)) {
      oldWidget.session.cancel(notify: false);
      _pointer = null;
    }
  }

  @override
  void dispose() {
    widget.session.cancel(notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          widget.semanticsLabel ??
          'Writing page for ${widget.letter}. Finger or stylus input.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: Colors.white,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final viewport = WritingViewport(constraints.biggest);
              return RawGestureDetector(
                gestures: {
                  EagerGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        EagerGestureRecognizer
                      >(EagerGestureRecognizer.new, (_) {}),
                },
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) {
                    if (!widget.enabled ||
                        _pointer != null ||
                        (event.kind == PointerDeviceKind.mouse &&
                            event.buttons != kPrimaryButton)) {
                      return;
                    }
                    _pointer = event.pointer;
                    widget.session.begin(viewport.toPage(event.localPosition));
                  },
                  onPointerMove: (event) {
                    if (_pointer == event.pointer) {
                      widget.session.move(viewport.toPage(event.localPosition));
                    }
                  },
                  onPointerUp: (event) {
                    if (_pointer == event.pointer) {
                      widget.session.end();
                      _pointer = null;
                    }
                  },
                  onPointerCancel: (event) {
                    if (_pointer == event.pointer) {
                      widget.session.cancel();
                      _pointer = null;
                    }
                  },
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _PaperPainter(
                        letter: widget.letter,
                        showReference: widget.showReference,
                      ),
                      foregroundPainter: WritingInkPainter(
                        widget.session,
                        inputEnabled: widget.enabled,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class WritingInkPainter extends CustomPainter {
  WritingInkPainter(this.session, {this.inputEnabled = true})
    : super(repaint: session);

  final WritingSession session;
  final bool inputEnabled;

  @override
  void paint(Canvas canvas, Size size) {
    final viewport = WritingViewport(size);
    canvas
      ..save()
      ..clipRect(viewport.bounds)
      ..translate(viewport.bounds.left, viewport.bounds.top)
      ..scale(viewport.scale);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = WritingSession.inkWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    for (final stroke in session.strokes) {
      paint.color = stroke.color;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.single,
          WritingSession.inkWidth / 2,
          Paint()..color = stroke.color,
        );
      } else {
        canvas.drawPath(stroke.path, paint);
      }
    }
    paint.color = session.color;
    if (session.activePointCount == 1) {
      canvas.drawCircle(
        session.activeStart,
        WritingSession.inkWidth / 2,
        Paint()..color = session.color,
      );
    } else if (session.activePointCount > 1) {
      canvas.drawPath(session.activePath, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(WritingInkPainter oldDelegate) =>
      session != oldDelegate.session ||
      inputEnabled != oldDelegate.inputEnabled;
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter({required this.letter, required this.showReference});

  final String letter;
  final bool showReference;

  @override
  void paint(Canvas canvas, Size size) {
    final viewport = WritingViewport(size);
    canvas
      ..save()
      ..translate(viewport.bounds.left, viewport.bounds.top)
      ..scale(viewport.scale);
    final guides = Paint()
      ..color = const Color(0xFFE6EDF7)
      ..strokeWidth = 2;
    for (final position in [250.0, 500.0, 750.0]) {
      for (var point = 40.0; point < 960; point += 18) {
        canvas
          ..drawLine(
            Offset(point, position),
            Offset(point + 3, position),
            guides,
          )
          ..drawLine(
            Offset(position, point),
            Offset(position, point + 3),
            guides,
          );
      }
    }
    if (showReference) {
      // A printed reference only, never a handwriting centreline or stroke order.
      final text = TextPainter(
        text: TextSpan(
          text: letter,
          style: const TextStyle(
            fontFamily: PremiumTeluguText.fontFamily,
            fontSize: 720,
            fontWeight: FontWeight.w500,
            color: Color(0xFF7890B2),
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final fit = math.min(1.0, math.min(840 / text.width, 860 / text.height));
      canvas
        ..save()
        ..translate(
          (1000 - text.width * fit) / 2,
          (1000 - text.height * fit) / 2,
        )
        ..scale(fit);
      text.paint(canvas, Offset.zero);
      canvas.restore();
      text.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) =>
      letter != oldDelegate.letter ||
      showReference != oldDelegate.showReference;
}
