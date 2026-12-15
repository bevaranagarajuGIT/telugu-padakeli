import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:telugu_padakeli/app/theme/app_colors.dart';
import 'package:telugu_padakeli/features/writing/writing_session.dart';

void _line(WritingSession session, Offset start, Offset end) {
  session
    ..begin(start)
    ..move(end)
    ..end();
}

void main() {
  test(
    'pen lifts stay separate; undo and undoable clear preserve earlier ink',
    () {
      final session = WritingSession();
      addTearDown(session.dispose);
      _line(session, const Offset(100, 100), const Offset(400, 400));
      session.selectInk(AppColors.purple);
      _line(session, const Offset(600, 100), const Offset(600, 500));
      expect(session.strokes.length, 2);
      expect(session.strokes.last.color, AppColors.purple);
      session.undo();
      expect(session.strokes.length, 1);
      expect(session.strokes.single.color, AppColors.actionBlue);
      session.clear();
      expect(session.hasInk, isFalse);
      session.undo();
      expect(session.strokes.single.points.last, const Offset(400, 400));
    },
  );

  test('a swept eraser removes crossing strokes and undo restores them', () {
    final session = WritingSession();
    addTearDown(session.dispose);
    _line(session, const Offset(100, 500), const Offset(900, 500));
    _line(session, const Offset(100, 950), const Offset(900, 950));
    session
      ..selectEraser()
      ..begin(const Offset(500, 100))
      ..move(const Offset(500, 800))
      ..end();
    expect(session.strokes.length, 1);
    expect(session.strokes.single.points.first.dy, 950);
    session.undo();
    expect(session.strokes.length, 2);
  });

  test('cancel rolls back ink or erasing without creating a new undo step', () {
    final session = WritingSession();
    addTearDown(session.dispose);
    session
      ..begin(const Offset(100, 100))
      ..move(const Offset(500, 500))
      ..cancel();
    expect(session.hasInk, isFalse);
    expect(session.canUndo, isFalse);
    _line(session, const Offset(100, 500), const Offset(900, 500));
    session
      ..selectEraser()
      ..begin(const Offset(500, 500));
    expect(session.hasInk, isFalse);
    session.cancel();
    expect(session.strokes.length, 1);
    session.undo();
    expect(session.hasInk, isFalse);
  });

  test('taps leave dots and choosing ink exits the whole-stroke eraser', () {
    final session = WritingSession();
    addTearDown(session.dispose);
    session
      ..begin(const Offset(500, 500))
      ..end();
    expect(session.strokes.single.points, [const Offset(500, 500)]);
    session
      ..selectEraser()
      ..begin(const Offset(500, 500))
      ..end();
    expect(session.hasInk, isFalse);
    session.selectInk(AppColors.purple);
    expect(session.tool, WritingTool.pencil);
    _line(session, const Offset(200, 200), const Offset(300, 300));
    expect(session.strokes.single.color, AppColors.purple);
  });

  test('a square coordinate space survives resizing without stretching', () {
    final phone = WritingViewport(const Size(300, 300));
    final tablet = WritingViewport(const Size(800, 600));
    expect(phone.toPage(const Offset(150, 150)), const Offset(500, 500));
    expect(tablet.toPage(const Offset(400, 300)), const Offset(500, 500));
    expect(tablet.bounds, const Rect.fromLTWH(100, 0, 600, 600));
    expect(tablet.toPage(const Offset(900, -20)), const Offset(1000, 0));
  });

  test('a full page reports its limit and clearing allows new input', () {
    final session = WritingSession();
    addTearDown(session.dispose);
    session.begin(Offset.zero);
    for (var index = 1; index < 100000; index++) {
      session.move(Offset((index % 1000).toDouble(), (index ~/ 1000) * 5.0));
    }
    session.end();
    expect(session.notice, contains('Undo or clear'));
    session
      ..selectEraser()
      ..begin(const Offset(100, 0))
      ..end();
    expect(session.notice, isNull);
    session.selectInk(AppColors.actionBlue);
    _line(session, const Offset(100, 100), const Offset(200, 200));
    session.clear();
    expect(session.notice, isNull);
    _line(session, const Offset(200, 200), const Offset(400, 400));
    expect(session.strokes.single.points.length, 2);
  });
}
