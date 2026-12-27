import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telugu_padakeli/features/writing/writing_canvas.dart';
import 'package:telugu_padakeli/features/writing/writing_letters.dart';
import 'package:telugu_padakeli/widgets/premium_telugu_text.dart';

void main() {
  testWidgets('every Telugu reference is centered and fills 75% of the pad', (
    tester,
  ) async {
    final letters = writingCollections
        .expand((collection) => collection.allLetters)
        .map((letter) => letter.text)
        .toSet()
        .toList();
    await tester.runAsync(() async {
      final font = FontLoader(PremiumTeluguText.fontFamily)
        ..addFont(rootBundle.load('assets/fonts/NotoSansTelugu-Medium.ttf'));
      await font.load();
    });
    const cell = 64;
    const columns = 8;
    const batchSize = 32;
    const sheet = ValueKey('reference-sheet');
    for (var start = 0; start < letters.length; start += batchSize) {
      final batch = letters.skip(start).take(batchSize).toList();
      await tester.runAsync(() async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                key: sheet,
                child: SizedBox(
                  width: (columns * cell).toDouble(),
                  child: Wrap(
                    children: [
                      for (final letter in batch)
                        SizedBox.square(
                          dimension: cell.toDouble(),
                          child: WritingReference(letter: letter),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await Future.wait(
          tester
              .widgetList<FutureBuilder<Rect>>(find.byType(FutureBuilder<Rect>))
              .map((builder) => builder.future!),
        );
      });
      await tester.pump();
      await tester.runAsync(() async {
        final image = await tester
            .renderObject<RenderRepaintBoundary>(find.byKey(sheet))
            .toImage();
        try {
          final bytes = (await image.toByteData())!;
          for (final (index, letter) in batch.indexed) {
            final originX = index % columns * cell;
            final originY = index ~/ columns * cell;
            var left = cell, top = cell, right = 0, bottom = 0;
            for (var y = 0; y < cell; y++) {
              for (var x = 0; x < cell; x++) {
                final offset = (originY + y) * image.width + originX + x;
                if (bytes.getUint8(offset * 4 + 3) < 32) continue;
                left = math.min(left, x);
                top = math.min(top, y);
                right = math.max(right, x + 1);
                bottom = math.max(bottom, y + 1);
              }
            }
            expect((left + right) / 2, closeTo(cell / 2, 1.5), reason: letter);
            expect((top + bottom) / 2, closeTo(cell / 2, 1.5), reason: letter);
            expect(
              math.max(right - left, bottom - top),
              closeTo(cell * 0.75, 2),
              reason: letter,
            );
          }
        } finally {
          image.dispose();
        }
      });
    }
  });
}
