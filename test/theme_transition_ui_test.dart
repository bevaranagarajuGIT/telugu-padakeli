import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/screens/home_screen.dart';
import 'package:telugu_padakeli/screens/settings_screen.dart';
import 'package:telugu_padakeli/widgets/crossword_grid.dart';
import 'package:telugu_padakeli/widgets/premium_telugu_text.dart';

import 'helpers/returning_user_app.dart';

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

  for (final (size, fontSize, systemScale) in [
    (const Size(375, 667), TeluguFontSize.normal, 1.0),
    (const Size(390, 844), TeluguFontSize.normal, 1.0),
    (const Size(430, 932), TeluguFontSize.normal, 1.0),
    (const Size(390, 844), TeluguFontSize.extraLarge, 1.0),
    (const Size(430, 932), TeluguFontSize.normal, 3.2),
  ]) {
    testWidgets(
      'settings dark/light round trip at $size, $fontSize, system=$systemScale',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = FakeViewPadding(
          top: size.height > 700 ? 59 : 20,
          bottom: size.height > 700 ? 34 : 0,
        );
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = systemScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpReturningUserApp(tester);
        await tester.pumpAndSettle();
        final settings = tester
            .element(find.byType(HomeScreen))
            .read<AppSettingsController>();
        settings.setFontSize(fontSize);
        await tester.pumpAndSettle();
        final actions = [
          for (final name in [
            'classic',
            'learn',
            'riddles',
            if (find
                .byKey(const ValueKey('home-writing'))
                .evaluate()
                .isNotEmpty)
              'writing',
            if (find
                .byKey(const ValueKey('home-culture'))
                .evaluate()
                .isNotEmpty)
              'culture',
            'daily',
            'progress',
          ])
            find.byKey(ValueKey('home-$name')),
        ];
        final original = actions.map(tester.getRect).toList();
        if (size.width == 430 && systemScale == 1) {
          final footer = find.textContaining('Start an activity.');
          final scrollable = find.descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          );
          final position = tester.state<ScrollableState>(scrollable).position;
          // When optional Home cards extend the page, verify its end is reachable.
          if (position.maxScrollExtent > 0) {
            position.jumpTo(position.maxScrollExtent);
            await tester.pumpAndSettle();
          }
          expect(
            tester.getTopLeft(find.byType(NavigationBar)).dy -
                tester.getBottomLeft(footer).dy,
            inInclusiveRange(0, 24),
            reason: 'The footer should be above the tabs without a large gap.',
          );
          position.jumpTo(position.minScrollExtent);
          await tester.pumpAndSettle();
        }
        for (final dark in [true, false, true, false]) {
          await tester.tap(find.byTooltip('Settings'));
          await tester.pumpAndSettle();
          final toggle = find.widgetWithText(SwitchListTile, 'డార్క్ మోడ్');
          await tester.ensureVisible(toggle);
          await tester.pumpAndSettle();
          await tester.tap(toggle);
          await tester.pumpAndSettle();
          expect(settings.darkMode, dark);
          expect(
            Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
            dark ? Brightness.dark : Brightness.light,
          );
          expect(tester.takeException(), isNull);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          for (var index = 0; index < actions.length; index++) {
            expect(tester.getRect(actions[index]), original[index]);
          }
          expect(tester.takeException(), isNull);
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets(
    'live appearance changes preserve Classic, practice, Riddles and Daily layouts',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(tester.view.reset);
      await pumpReturningUserApp(tester);
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(HomeScreen));
      final settings = context.read<AppSettingsController>();
      final progress = context.read<LearningProgress>();

      Future<void> tap(String key) async {
        final finder = find.byKey(ValueKey(key));
        await tester.ensureVisible(finder);
        await tester.runAsync(() async {
          await tester.tap(finder);
          await tester.pumpAndSettle();
        });
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> checkAppearance(Finder content) async {
        final before = tester.getSize(content);
        for (final dark in [true, false]) {
          settings.setDarkMode(dark);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
          await tester.pumpAndSettle();
          expect(tester.getSize(content), before);
          expect(
            Theme.of(tester.element(content)).brightness,
            dark ? Brightness.dark : Brightness.light,
          );
          expect(tester.takeException(), isNull);
        }
      }

      await tap('nav-classic');
      await tap('difficulty-Beginner');
      await tap('akshara-ఆ');
      await checkAppearance(find.byType(CrosswordGrid));
      expect(progress.board('classic')['cells'], contains('ఆ'));
      final board = Map<String, dynamic>.from(progress.board('classic'));

      await tap('nav-learn');
      await tap('kids-legacy');
      await tap('kids-answer-లం');
      final practice = Map<String, dynamic>.from(progress.practice);
      await checkAppearance(find.byKey(const ValueKey('kids-question-panel')));
      expect(progress.practice, practice);
      expect(progress.practice['choice'], 'లం');

      await tap('nav-progress');
      await checkAppearance(
        find.byKey(const ValueKey('progress-first-surface')),
      );
      await tap('nav-home');
      await tap('home-riddles');
      await tap('riddle-level-spark');
      await checkAppearance(find.byKey(const ValueKey('riddle-progress')));
      await tap('riddle-levels-back');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tap('home-daily');
      await checkAppearance(find.byType(CrosswordGrid));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap('nav-classic');
      expect(progress.board('classic'), board);
      expect(progress.practice, practice);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
