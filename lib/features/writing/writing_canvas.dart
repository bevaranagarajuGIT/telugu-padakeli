import 'dart:math' as math;
import 'dart:ui' as ui;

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
                      painter: const _PaperPainter(),
                      foregroundPainter: WritingInkPainter(
                        widget.session,
                        inputEnabled: widget.enabled,
                      ),
                      child: widget.showReference
                          ? WritingReference(letter: widget.letter)
                          : const SizedBox.expand(),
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
  const _PaperPainter();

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
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) => false;
}

class WritingReference extends StatelessWidget {
  const WritingReference({
    required this.letter,
    this.color = const Color(0xFF7890B2),
    super.key,
  });

  final String letter;
  final Color color;
  static final _boundsByLetter = <String, Future<Rect>>{};

  @override
  Widget build(BuildContext context) => FutureBuilder<Rect>(
    key: ValueKey(letter),
    future: _boundsByLetter.putIfAbsent(letter, () => _measure(letter)),
    builder: (context, snapshot) {
      if (snapshot.hasError) return ErrorWidget(snapshot.error!);
      final bounds = snapshot.data;
      return CustomPaint(
        painter: bounds == null
            ? null
            : _ReferencePainter(letter, color, bounds),
        child: const SizedBox.expand(),
      );
    },
  );

  static TextPainter _text(String letter, Color color) => TextPainter(
    text: TextSpan(
      text: letter,
      style: TextStyle(
        fontFamily: PremiumTeluguText.fontFamily,
        fontSize: 128,
        fontWeight: FontWeight.w500,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  static Future<Rect> _measure(String letter) async {
    // Paragraph metrics include whitespace; measure the shaped glyph's actual ink.
    const inset = 64;
    final text = _text(letter, Colors.black);
    final width = text.width.ceil() + 2 * inset;
    final height = text.height.ceil() + 2 * inset;
    final recorder = ui.PictureRecorder();
    text.paint(Canvas(recorder), Offset(inset.toDouble(), inset.toDouble()));
    text.dispose();
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(width, height);
      try {
        final pixels = await image.toByteData();
        if (pixels == null) {
          throw StateError('Could not read writing reference pixels: $letter');
        }
        var left = width, top = height, right = 0, bottom = 0;
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            if (pixels.getUint8(4 * (y * width + x) + 3) < 32) continue;
            left = math.min(left, x);
            top = math.min(top, y);
            right = math.max(right, x + 1);
            bottom = math.max(bottom, y + 1);
          }
        }
        if (right <= left || bottom <= top) {
          throw StateError('No visible ink for writing reference: $letter');
        }
        return Rect.fromLTRB(
          (left - inset).toDouble(),
          (top - inset).toDouble(),
          (right - inset).toDouble(),
          (bottom - inset).toDouble(),
        );
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}

class _ReferencePainter extends CustomPainter {
  const _ReferencePainter(this.letter, this.color, this.ink);

  final String letter;
  final Color color;
  final Rect ink;

  @override
  void paint(Canvas canvas, Size size) {
    final text = WritingReference._text(letter, color);
    final scale = size.shortestSide * 0.75 / ink.size.longestSide;
    final center = size.center(Offset.zero) - ink.center * scale;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale);
    text.paint(canvas, Offset.zero);
    canvas.restore();
    text.dispose();
  }

  @override
  bool shouldRepaint(_ReferencePainter oldDelegate) =>
      letter != oldDelegate.letter ||
      color != oldDelegate.color ||
      ink != oldDelegate.ink;
}
