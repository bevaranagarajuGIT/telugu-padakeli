import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../app/theme/app_colors.dart';

enum WritingTool { pencil, eraser }

class InkStroke {
  InkStroke(Iterable<Offset> points, this.color)
    : points = List.unmodifiable(points);

  final List<Offset> points;
  final Color color;
  late final Path path = Path()..addPolygon(points, false);
}

/// Coordinates belong to a square page, not the current screen dimensions.
class WritingViewport {
  WritingViewport(Size size)
    : bounds = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.shortestSide,
        height: size.shortestSide,
      );

  static const extent = 1000.0;
  final Rect bounds;
  double get scale => bounds.width / extent;

  Offset toPage(Offset position) => Offset(
    ((position.dx - bounds.left) / scale).clamp(0, extent),
    ((position.dy - bounds.top) / scale).clamp(0, extent),
  );
}

class WritingSession extends ChangeNotifier {
  static const inkWidth = 13.0;
  static const _eraserRadius = 34.0;
  static const _pointLimit = 24000;
  static const _undoLimit = 24;

  final _strokes = <InkStroke>[];
  final _history = <List<InkStroke>>[];
  final _points = <Offset>[];
  final updates = ValueNotifier<int>(0);
  List<InkStroke>? _beforeGesture;
  Path _activePath = Path();
  Offset? _lastEraserPoint;
  int _storedPoints = 0;
  Color _color = AppColors.actionBlue;
  WritingTool _tool = WritingTool.pencil;
  String? _notice;

  Iterable<InkStroke> get strokes => _strokes;
  Path get activePath => _activePath;
  int get activePointCount => _points.length;
  Offset get activeStart => _points.first;
  Color get color => _color;
  WritingTool get tool => _tool;
  String? get notice => _notice;
  bool get isDrawing => _beforeGesture != null;
  bool get hasInk => _strokes.isNotEmpty || _points.isNotEmpty;
  bool get canUndo => !isDrawing && _history.isNotEmpty;

  void selectInk(Color color) {
    cancel();
    _color = color;
    _tool = WritingTool.pencil;
    _changed();
  }

  void selectEraser() {
    cancel();
    _tool = _tool == WritingTool.eraser
        ? WritingTool.pencil
        : WritingTool.eraser;
    _changed();
  }

  void begin(Offset point) {
    if (isDrawing) return;
    if (_tool == WritingTool.pencil && _storedPoints >= _pointLimit) {
      _pageFull();
      return;
    }
    _beforeGesture = List.of(_strokes);
    if (_tool == WritingTool.pencil) {
      _points.add(point);
      _activePath.moveTo(point.dx, point.dy);
    } else {
      _lastEraserPoint = point;
      _erase(point, point);
    }
    _changed();
  }

  void move(Offset point) {
    if (!isDrawing) return;
    if (_tool == WritingTool.eraser) {
      _erase(_lastEraserPoint!, point);
      _lastEraserPoint = point;
      notifyListeners();
      return;
    }
    if ((_points.last - point).distance < 1) return;
    if (_storedPoints + _points.length >= _pointLimit) {
      _pageFull();
      return;
    }
    _points.add(point);
    _activePath.lineTo(point.dx, point.dy);
    notifyListeners();
  }

  void end() {
    final before = _beforeGesture;
    if (before == null) return;
    if (_points.isNotEmpty) {
      _strokes.add(InkStroke(_points, _color));
    }
    if (_points.isNotEmpty || before.length != _strokes.length) {
      _remember(before);
    }
    _resetGesture();
    _recount();
    _changed();
  }

  void cancel({bool notify = true}) {
    final before = _beforeGesture;
    if (before == null) return;
    _strokes
      ..clear()
      ..addAll(before);
    _resetGesture();
    _recount();
    if (notify) _changed();
  }

  void undo() {
    cancel();
    if (_history.isEmpty) return;
    _strokes
      ..clear()
      ..addAll(_history.removeLast());
    _notice = null;
    _recount();
    _changed();
  }

  void clear() {
    cancel();
    if (_strokes.isEmpty) return;
    _remember(List.of(_strokes));
    _strokes.clear();
    _storedPoints = 0;
    _notice = null;
    _changed();
  }

  void _erase(Offset from, Offset to) {
    _strokes.removeWhere((stroke) {
      final points = stroke.points;
      if (points.length == 1) {
        return _distanceToSegment(points.single, from, to) <= _eraserRadius;
      }
      for (var index = 1; index < points.length; index++) {
        if (_segmentsNear(
          from,
          to,
          points[index - 1],
          points[index],
          _eraserRadius + inkWidth / 2,
        )) {
          return true;
        }
      }
      return false;
    });
  }

  void _remember(List<InkStroke> before) {
    _history.add(before);
    if (_history.length > _undoLimit) _history.removeAt(0);
  }

  void _resetGesture() {
    _beforeGesture = null;
    _points.clear();
    _activePath = Path();
    _lastEraserPoint = null;
  }

  void _recount() {
    _storedPoints = _strokes.fold(
      0,
      (sum, stroke) => sum + stroke.points.length,
    );
    if (_storedPoints < _pointLimit) _notice = null;
  }

  void _pageFull() {
    if (_notice != null) return;
    _notice = 'This page is full. Undo or clear to keep practising.';
    _changed();
  }

  void _changed() {
    notifyListeners();
    updates.value++;
  }

  @override
  void dispose() {
    updates.dispose();
    super.dispose();
  }
}

double _distanceToSegment(Offset point, Offset start, Offset end) {
  final line = end - start;
  if (line.distanceSquared == 0) return (point - start).distance;
  final relative = point - start;
  final fraction =
      ((relative.dx * line.dx + relative.dy * line.dy) / line.distanceSquared)
          .clamp(0.0, 1.0);
  return (point - (start + line * fraction)).distance;
}

bool _segmentsNear(Offset a, Offset b, Offset c, Offset d, double tolerance) {
  final first = b - a;
  final second = d - c;
  final denominator = _cross(first, second);
  if (denominator.abs() > 0.000001) {
    final delta = c - a;
    final t = _cross(delta, second) / denominator;
    final u = _cross(delta, first) / denominator;
    if (t >= 0 && t <= 1 && u >= 0 && u <= 1) return true;
  }
  return math.min(
        math.min(_distanceToSegment(a, c, d), _distanceToSegment(b, c, d)),
        math.min(_distanceToSegment(c, a, b), _distanceToSegment(d, a, b)),
      ) <=
      tolerance;
}

double _cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;
