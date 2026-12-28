import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/screens/settings_screen.dart';
import 'package:telugu_padakeli/services/learning_store.dart';
import 'package:telugu_padakeli/widgets/premium_telugu_text.dart';

const _resetLabel = 'అభ్యాస పురోగతి తొలగించు / Reset progress';
const _goalLabel = '3 ప్రశ్నలు / questions';

RenderParagraph _paragraph(WidgetTester tester, Finder text) =>
    tester.renderObject<RenderParagraph>(text);

// A paragraph squeezed below its natural height is clipped by RenderParagraph.
void _expectUnclipped(WidgetTester tester, Finder text, String reason) {
  final paragraph = _paragraph(tester, text);
  expect(
    paragraph.size.height,
    greaterThanOrEqualTo(
      paragraph.getMaxIntrinsicHeight(paragraph.size.width) - 0.5,
    ),
    reason: reason,
  );
}

void main() {
  setUpAll(() async {
    for (final (family, file) in [
      (PremiumTeluguText.fontFamily, 'NotoSansTelugu'),
      ('Roboto', 'Roboto'),
    ]) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        loader.addFont(rootBundle.load('assets/fonts/$file-$weight.ttf'));
      }
      await loader.load();
    }
  });

  for (final size in const [
    Size(320, 568),
    Size(360, 640),
    Size(360, 800),
    Size(390, 844),
    Size(412, 915),
    Size(430, 932),
    Size(600, 960),
    Size(800, 1280),
  ]) {
    for (final scale in [1.0, 1.25, 1.5, 2.0]) {
      testWidgets('Settings daily goal and Reset progress are not clipped at '
          '${size.width.toInt()}x${size.height.toInt()} '
          '${(scale * 100).round()}% in both language modes', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final progress = LearningProgress(
          MemoryLearningStore(),
          autoSave: false,
        );
        progress.recordAnswer('kept-answer', true);
        final settings = AppSettingsController(progress: progress);
        addTearDown(settings.dispose);
        addTearDown(progress.dispose);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: progress),
              ChangeNotifierProvider.value(value: settings),
            ],
            child: MaterialApp(
              theme: AppTheme.light(1),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final helper in [false, true]) {
          settings.setEnglishHelper(helper);
          await tester.pumpAndSettle();
          final mode = 'englishHelper=$helper';

          final goal = find.byKey(const ValueKey('daily-goal-setting'));
          await tester.ensureVisible(goal);
          await tester.pumpAndSettle();
          final selected = find.descendant(
            of: goal,
            matching: find.text(_goalLabel),
          );
          expect(selected, findsOneWidget, reason: mode);
          _expectUnclipped(tester, selected, 'daily goal $mode');
          final goalRect = tester.getRect(goal);
          final selectedRect = tester.getRect(selected);
          expect(selectedRect.top, greaterThanOrEqualTo(goalRect.top));
          expect(selectedRect.bottom, lessThanOrEqualTo(goalRect.bottom));
          expect(tester.getSize(goal).height, greaterThanOrEqualTo(48));

          final reset = find.byKey(const ValueKey('reset-progress-setting'));
          await tester.ensureVisible(reset);
          await tester.pumpAndSettle();
          final label = find.descendant(
            of: reset,
            matching: find.text(_resetLabel),
          );
          expect(label, findsOneWidget, reason: mode);
          _expectUnclipped(tester, label, 'reset label $mode');
          final button = tester.getRect(reset);
          final text = tester.getRect(label);
          // Telugu vowel marks rise above the line box; keep them off the
          // outline at every scale.
          expect(text.top - button.top, greaterThanOrEqualTo(8), reason: mode);
          expect(
            button.bottom - text.bottom,
            greaterThanOrEqualTo(8),
            reason: mode,
          );
          expect(button.height, greaterThanOrEqualTo(48), reason: mode);
          expect(button.width, greaterThanOrEqualTo(48), reason: mode);
          expect(reset.hitTestable(), findsOneWidget, reason: mode);
        }

        // The confirmation still guards progress; cancelling keeps it.
        await tester.tap(find.byKey(const ValueKey('reset-progress-setting')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('reset-progress-cancel')), findsOne);
        await tester.tap(find.byKey(const ValueKey('reset-progress-cancel')));
        await tester.pumpAndSettle();
        expect(progress.checkedQuestions, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
