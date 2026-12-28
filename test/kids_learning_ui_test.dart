import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/app/theme/app_colors.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/core/kids_learning_controller.dart';
import 'package:telugu_padakeli/models/kids_learning.dart';
import 'package:telugu_padakeli/models/telugu_akshara.dart';
import 'package:telugu_padakeli/screens/kids_activity_screen.dart';
import 'package:telugu_padakeli/screens/kids_learning_screen.dart';
import 'package:telugu_padakeli/screens/settings_screen.dart';
import 'package:telugu_padakeli/services/kids_learning_service.dart';
import 'package:telugu_padakeli/widgets/bal_hanuman_character.dart';
import 'package:telugu_padakeli/widgets/engagement_motion.dart';
import 'package:telugu_padakeli/widgets/premium_telugu_text.dart';
import 'helpers/returning_user_app.dart';

Widget _host(
  Widget screen,
  AppSettingsController settings, {
  bool dark = false,
  double systemScale = 1,
  double appScale = 1,
  bool reducedMotion = true,
}) => ChangeNotifierProvider.value(
  value: settings,
  child: MaterialApp(
    theme: dark ? AppTheme.dark(appScale) : AppTheme.light(appScale),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(systemScale),
        disableAnimations: reducedMotion,
      ),
      child: child!,
    ),
    home: screen,
  ),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _completeSession(KidsActivitySession session) {
  for (final question in session.activity.questions) {
    if (session.activity.type == KidsActivityType.builder) {
      final unused = List.generate(question.tiles.length, (i) => i);
      for (final akshara in TeluguAkshara.split(question.answer)) {
        final index = unused.firstWhere((i) => question.tiles[i] == akshara);
        unused.remove(index);
        session.selectTile(index);
      }
    } else {
      session.selectChoice(question.answer);
    }
    session.check();
    session.next();
  }
}

void main() {
  final activities = const KidsLearningService().getActivities();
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

  testWidgets('activity cards expose button actions, not progress-bar roles', (
    tester,
  ) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(KidsLearningScreen(onBack: () {}), settings));
    await tester.pumpAndSettle();
    final activity = find.byKey(const ValueKey('kids-activity-pictures'));
    await Scrollable.ensureVisible(tester.element(activity));
    await tester.pumpAndSettle();
    final data = tester.getSemantics(activity).getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(data.label, contains('0 / 5'));
    semantics.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('builder editing buttons remain compact on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettingsController();
    final session = KidsActivitySession(
      activities.firstWhere((activity) => activity.id == 'builder'),
      () {},
    );
    addTearDown(settings.dispose);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _host(KidsActivityScreen(session: session), settings),
    );
    await tester.pumpAndSettle();
    for (final key in ['learning-undo', 'learning-clear']) {
      expect(
        tester.getSize(find.byKey(ValueKey(key))).height,
        inInclusiveRange(48, 88),
      );
    }
    expect(tester.takeException(), isNull);
  });

  for (final (category, id) in [
    (LearningCategory.early, 'letters-4'),
    (LearningCategory.explorers, 'builder-3'),
    (LearningCategory.champions, 'meanings-3'),
    (LearningCategory.early, 'pictures-discover'),
    (LearningCategory.early, 'pictures-nature'),
    (LearningCategory.early, 'pictures-notice'),
    (LearningCategory.early, 'letters-food'),
    (LearningCategory.early, 'letters-outdoors'),
    (LearningCategory.explorers, 'builder-home'),
    (LearningCategory.explorers, 'builder-journey'),
    (LearningCategory.explorers, 'completion-everyday'),
    (LearningCategory.explorers, 'situations-school'),
    (LearningCategory.explorers, 'science-observe'),
    (LearningCategory.champions, 'words-context'),
    (LearningCategory.champions, 'nature-care'),
    (LearningCategory.champions, 'traditions-arts'),
    (LearningCategory.champions, 'digital-choices'),
    (LearningCategory.champions, 'practical-reasoning'),
  ]) {
    testWidgets('new $id activity opens from its path and accepts an answer', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final settings = AppSettingsController()..setEnglishHelper(true);
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        _host(KidsLearningScreen(onBack: () {}), settings),
      );
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.byKey(ValueKey('kids-category-${category.name}')),
      );
      await _tap(tester, find.byKey(ValueKey('kids-activity-$id')));
      final session = tester
          .widget<KidsActivityScreen>(find.byType(KidsActivityScreen))
          .session;
      expect(session.activity.id, id);
      expect(find.text(session.question.englishPrompt), findsOneWidget);
      if (session.activity.type == KidsActivityType.builder) {
        final unused = List.generate(session.question.tiles.length, (i) => i);
        for (final akshara in TeluguAkshara.split(session.question.answer)) {
          final index = unused.firstWhere(
            (i) => session.question.tiles[i] == akshara,
          );
          unused.remove(index);
          await _tap(tester, find.byKey(ValueKey('learning-tile-$index')));
        }
      } else {
        await _tap(
          tester,
          find.byKey(ValueKey('learning-choice-${session.question.answer}')),
        );
      }
      if (session.answerState != KidsAnswerState.correct) {
        await _tap(tester, find.byKey(const ValueKey('learning-check')));
      }
      expect(session.answerState, KidsAnswerState.correct);
      await _tap(tester, find.byKey(const ValueKey('learning-next')));
      expect(session.index, 1);
      expect(session.score, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final dark in [false, true]) {
    testWidgets(
      'expanded phrase choices and feedback fit enlarged text, dark=$dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final settings = AppSettingsController()..setEnglishHelper(true);
        final session = KidsActivitySession(
          activities.firstWhere((activity) => activity.id == 'digital-choices'),
          () {},
        );
        addTearDown(settings.dispose);
        addTearDown(session.dispose);
        await tester.pumpWidget(
          _host(
            KidsActivityScreen(session: session),
            settings,
            dark: dark,
            appScale: 1.4,
            systemScale: 3.2,
          ),
        );
        await tester.pumpAndSettle();
        for (final question in session.activity.questions) {
          final wrong = question.choices.firstWhere(
            (choice) => choice.telugu != question.answer,
          );
          await _tap(
            tester,
            find.byKey(ValueKey('learning-choice-${wrong.telugu}')),
          );
          await _tap(tester, find.byKey(const ValueKey('learning-check')));
          expect(session.answerState, KidsAnswerState.incorrect);
          await _tap(
            tester,
            find.byKey(ValueKey('learning-choice-${question.answer}')),
          );
          await _tap(tester, find.byKey(const ValueKey('learning-check')));
          expect(session.answerState, KidsAnswerState.correct);
          expect(find.text(question.englishExplanation), findsOneWidget);
          settings.setEnglishHelper(false);
          await tester.pumpAndSettle();
          expect(find.text(question.englishExplanation), findsNothing);
          expect(find.text(question.explanation), findsOneWidget);
          await _tap(tester, find.byKey(const ValueKey('learning-next')));
          settings.setEnglishHelper(true);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: question.id);
        }
        expect(session.complete, isTrue);
        expect(session.score, 7);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('next stays reachable on a small phone, dark=$dark', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final settings = AppSettingsController()..setEnglishHelper(true);
      final learning = KidsLearningController();
      addTearDown(settings.dispose);
      addTearDown(learning.dispose);
      final session = learning.sessionFor(
        activities.firstWhere(
          (activity) => activity.type == KidsActivityType.letter,
        ),
      );
      await tester.pumpWidget(
        _host(
          KidsActivityScreen(session: session, learning: learning),
          settings,
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      session.selectChoice(session.question.answer);
      expect(session.check(), isTrue);
      await tester.pumpAndSettle();
      final next = find.byKey(const ValueKey('learning-next'));
      expect(next.hitTestable(), findsOneWidget);
      final viewport = tester.getRect(
        find.byKey(const ValueKey('kids-activity-scroll')),
      );
      final button = tester.getRect(next);
      expect(button.top, greaterThanOrEqualTo(viewport.bottom));
      expect(button.bottom, lessThanOrEqualTo(640));
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(session.index, 1);
      expect(
        tester
            .state<ScrollableState>(
              find.descendant(
                of: find.byKey(const ValueKey('kids-activity-scroll')),
                matching: find.byType(Scrollable),
              ),
            )
            .position
            .pixels,
        0,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final (size, appScale, systemScale, dark, reduced) in [
    (const Size(411, 914), 1.0, 1.0, false, false),
    (const Size(320, 568), 1.0, 1.0, true, true),
    (const Size(390, 844), 1.4, 1.3, true, false),
    (const Size(568, 320), 1.0, 1.0, false, true),
  ]) {
    testWidgets(
      'answer feedback reveals itself above Next at $size app=$appScale system=$systemScale',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final settings = AppSettingsController()..setEnglishHelper(true);
        final session = KidsActivitySession(
          activities.firstWhere((activity) => activity.id == 'letters-4'),
          () {},
        );
        addTearDown(settings.dispose);
        addTearDown(session.dispose);
        await tester.pumpWidget(
          _host(
            KidsActivityScreen(session: session),
            settings,
            appScale: appScale,
            systemScale: systemScale,
            dark: dark,
            reducedMotion: reduced,
          ),
        );
        await tester.pumpAndSettle();
        for (final correct in [false, true]) {
          final choice = session.choices.firstWhere(
            (choice) => (choice.telugu == session.question.answer) == correct,
          );
          await _tap(
            tester,
            find.byKey(ValueKey('learning-choice-${choice.telugu}')),
          );
          final feedback = tester.getRect(
            find.byKey(
              ValueKey(correct ? 'learning-correct' : 'learning-retry'),
            ),
          );
          expect(
            tester
                .widget<AnswerCharacterCelebration>(
                  find.byType(AnswerCharacterCelebration),
                )
                .animate,
            correct,
          );
          final viewport = tester.getRect(
            find.byKey(const ValueKey('kids-activity-scroll')),
          );
          expect(feedback.top, greaterThanOrEqualTo(viewport.top - 0.01));
          expect(feedback.top, lessThan(viewport.bottom));
          expect(
            find.byKey(const ValueKey('answer-celebration-popup')),
            findsNothing,
          );
          if (feedback.height <= viewport.height) {
            expect(feedback.bottom, lessThanOrEqualTo(viewport.bottom + 0.01));
          } else {
            await Scrollable.ensureVisible(
              tester.element(find.text(session.question.englishExplanation)),
              alignment: 1,
            );
            await tester.pumpAndSettle();
            expect(
              find.text(session.question.englishExplanation).hitTestable(),
              findsOneWidget,
            );
          }
          expect(session.index, 0);
        }
        final footer = tester.getRect(
          find.byKey(const ValueKey('learning-action-footer')),
        );
        expect(
          find.byKey(const ValueKey('learning-next')).hitTestable(),
          findsOneWidget,
        );
        expect(
          tester
              .getRect(find.byKey(const ValueKey('kids-activity-scroll')))
              .bottom,
          lessThanOrEqualTo(footer.top),
        );
        await _tap(tester, find.byKey(const ValueKey('learning-next')));
        expect(session.index, 1);
        final scroll = tester.state<ScrollableState>(
          find.descendant(
            of: find.byKey(const ValueKey('kids-activity-scroll')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(scroll.position.pixels, 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('restored correct answer reveals its full feedback above Next', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettingsController()..setEnglishHelper(true);
    final session = KidsActivitySession(
      activities.firstWhere((activity) => activity.id == 'letters-4'),
      () {},
    );
    addTearDown(settings.dispose);
    addTearDown(session.dispose);
    session.selectChoice(session.question.answer);
    session.check();
    await tester.pumpWidget(
      _host(
        KidsActivityScreen(session: session),
        settings,
        reducedMotion: false,
      ),
    );
    await tester.pumpAndSettle();
    final viewport = tester.getRect(
      find.byKey(const ValueKey('kids-activity-scroll')),
    );
    final feedback = tester.getRect(
      find.byKey(const ValueKey('learning-correct')),
    );
    expect(feedback.top, greaterThanOrEqualTo(viewport.top));
    expect(feedback.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(
      find.text(session.question.englishExplanation).hitTestable(),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('learning-next')).hitTestable(),
      findsOneWidget,
    );
    expect(session.index, 0);
    expect(session.score, 1);
    expect(
      tester
          .widget<AnswerCharacterCelebration>(
            find.byType(AnswerCharacterCelebration),
          )
          .animate,
      isFalse,
    );
    expect(find.byKey(const ValueKey('answer-hanuman-artwork')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Learn alternates wave and clap after retries with Next usable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 914);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettingsController();
    final session = KidsActivitySession(
      activities.firstWhere((activity) => activity.id == 'letters-4'),
      () {},
    );
    addTearDown(settings.dispose);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      _host(
        KidsActivityScreen(session: session),
        settings,
        reducedMotion: false,
      ),
    );
    await tester.pumpAndSettle();
    for (var index = 0; index < 3; index++) {
      if (index == 1) {
        session.selectChoice(
          session.choices
              .firstWhere(
                (choice) => !TeluguAkshara.equivalent(
                  choice.telugu,
                  session.question.answer,
                ),
              )
              .telugu,
        );
        session.check();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('answer-hanuman-artwork')),
          findsNothing,
        );
      }
      session.selectChoice(session.question.answer);
      session.check();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        tester
            .widget<BalHanumanArtwork>(
              find.byKey(const ValueKey('answer-hanuman-artwork')),
            )
            .gesture,
        index.isEven ? BalHanumanGesture.wave : BalHanumanGesture.clap,
      );
      expect(session.score, index + 1);
      final next = find.byKey(const ValueKey('learning-next'));
      expect(next.hitTestable(), findsOneWidget);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(session.index, index + 1);
      expect(session.score, index + 1);
      expect(
        find.byKey(const ValueKey('answer-hanuman-artwork')),
        findsNothing,
      );
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final finishDelay in [0, 250, 1200]) {
    testWidgets('Finish activity works after ${finishDelay}ms and on replay', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 914);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final settings = AppSettingsController()..setEnglishHelper(true);
      final learning = KidsLearningController();
      final session = learning.sessionFor(
        activities.firstWhere((activity) => activity.id == 'letters-food'),
      );
      addTearDown(settings.dispose);
      addTearDown(learning.dispose);
      await tester.pumpWidget(
        _host(
          KidsActivityScreen(session: session, learning: learning),
          settings,
          reducedMotion: false,
        ),
      );
      await tester.pumpAndSettle();
      for (var round = 0; round < 2; round++) {
        while (session.index < session.activity.questions.length - 1) {
          session.selectChoice(session.question.answer);
          session.check();
          session.next();
        }
        await tester.pumpAndSettle();
        final answer = find.byKey(
          ValueKey('learning-choice-${session.question.answer}'),
        );
        await tester.ensureVisible(answer);
        await tester.pumpAndSettle();
        await tester.tap(answer);
        await tester.pump();
        await tester.pump(Duration(milliseconds: finishDelay));
        expect(find.text('Finish activity'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('learning-next')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.byKey(const ValueKey('answer-hanuman-artwork')),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
        expect(session.complete, isTrue);
        expect(
          find.byKey(const ValueKey('learning-completion-heading')),
          findsOneWidget,
        );
        expect(learning.stars, 1);
        expect(tester.takeException(), isNull);
        if (round == 0) {
          await _tap(tester, find.byKey(const ValueKey('learning-restart')));
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('kids welcome leaves room for the activities', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettingsController();
    addTearDown(settings.dispose);
    await tester.pumpWidget(_host(KidsLearningScreen(onBack: () {}), settings));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const ValueKey('kids-welcome-panel'))).height,
      lessThan(200),
    );
    expect(
      find.byKey(const ValueKey('kids-activity-pictures')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'age selection shows only corresponding activities and preserves Telugu',
    (tester) async {
      final settings = AppSettingsController();
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        _host(KidsLearningScreen(onBack: () {}), settings),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('kids-activity-pictures')),
        findsOneWidget,
      );
      final semantics = tester.ensureSemantics();
      await tester.pump();
      Finder badge(LearningCategory category) =>
          find.byKey(ValueKey('kids-category-${category.name}'));
      for (final category in LearningCategory.values) {
        final target = badge(category);
        final data = tester.getSemantics(target).getSemanticsData();
        // English Helper is off by default: the badge is announced in Telugu.
        expect(data.label, contains('${category.title},'));
        expect(data.label, contains('వయస్సు ${category.ages}'));
        expect(data.label, isNot(contains(category.english)));
        expect(data.label, isNot(contains('ages ')));
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        expect(
          find.descendant(of: target, matching: find.text(category.ages)),
          findsOneWidget,
        );
      }
      settings.setEnglishHelper(true);
      await tester.pumpAndSettle();
      for (final category in LearningCategory.values) {
        final data = tester.getSemantics(badge(category)).getSemanticsData();
        expect(data.label, contains('${category.english},'));
        expect(data.label, contains('ages ${category.ages}'));
      }
      final featuredEnglish = find.descendant(
        of: find.byKey(const ValueKey('kids-trail-featured')),
        matching: find.text('Picture matching'),
      );
      expect(featuredEnglish, findsOneWidget);
      settings.setEnglishHelper(false);
      await tester.pumpAndSettle();
      expect(featuredEnglish, findsNothing);
      semantics.dispose();
      expect(
        find.byKey(const ValueKey('kids-activity-meanings')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('kids-activity-pictures')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const ValueKey('kids-category-explorers')));
      expect(
        find.descendant(
          of: badge(LearningCategory.early),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: badge(LearningCategory.explorers),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('kids-activity-completion-0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('kids-activity-builder')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('kids-activity-pictures')),
        findsNothing,
      );
      await _tap(tester, find.byKey(const ValueKey('kids-category-champions')));
      expect(
        find.byKey(const ValueKey('kids-activity-meanings')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('kids-activity-completion-2')),
        findsOneWidget,
      );
      settings.setEnglishHelper(true);
      await tester.pumpAndSettle();
      final meanings = find.ancestor(
        of: find.byKey(const ValueKey('kids-activity-meanings')),
        matching: find.byType(Tooltip),
      );
      expect(
        tester.widget<Tooltip>(meanings).message,
        contains('Meaning match'),
      );
      expect(
        tester.widget<Tooltip>(meanings).message,
        contains('అర్థాన్ని గుర్తించు'),
      );
      settings.setEnglishHelper(false);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Tooltip>(meanings).message,
        isNot(contains('Meaning match')),
      );
      expect(
        tester.widget<Tooltip>(meanings).message,
        contains('అర్థాన్ని గుర్తించు'),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('every age path has one trail stop per round, in order', (
    tester,
  ) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);
    await tester.pumpWidget(_host(KidsLearningScreen(onBack: () {}), settings));
    await tester.pumpAndSettle();

    final trail = find.byKey(const ValueKey('kids-trail-stops'));
    for (final category in LearningCategory.values) {
      await _tap(
        tester,
        find.byKey(ValueKey('kids-category-${category.name}')),
      );
      final path = activities.where(
        (item) => item.categories.contains(category),
      );
      final stops = find.descendant(of: trail, matching: find.byType(InkWell));
      expect(
        tester.widgetList<InkWell>(stops).map((stop) => stop.key),
        orderedEquals([
          ValueKey('kids-trail-stop-${path.first.id}'),
          for (final activity in path.skip(1))
            ValueKey('kids-activity-${activity.id}'),
        ]),
      );
    }

    final lastStop = find
        .descendant(of: trail, matching: find.byType(InkWell))
        .last;
    await _tap(tester, lastStop);
    final game = tester.widget<KidsActivityScreen>(
      find.byType(KidsActivityScreen),
    );
    expect(
      game.session.activity.id,
      activities
          .lastWhere(
            (item) => item.categories.contains(LearningCategory.champions),
          )
          .id,
    );
  });

  for (final dark in [false, true]) {
    testWidgets(
      'vibrant quiz keeps clear answer states and contrast dark=$dark',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final settings = AppSettingsController()..setEnglishHelper(true);
        final session = KidsActivitySession(
          activities.firstWhere(
            (activity) => activity.type == KidsActivityType.picture,
          ),
          () {},
        );
        addTearDown(settings.dispose);
        addTearDown(session.dispose);
        await tester.pumpWidget(
          _host(KidsActivityScreen(session: session), settings, dark: dark),
        );
        await tester.pumpAndSettle();
        final scheme = Theme.of(
          tester.element(find.byType(KidsActivityScreen)),
        ).colorScheme;
        for (final key in [
          'learning-progress-panel',
          'learning-question-panel',
        ]) {
          final decoration =
              tester.widget<Container>(find.byKey(ValueKey(key))).decoration!
                  as BoxDecoration;
          expect(decoration.color, isNot(scheme.surface));
        }
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .minHeight,
          8,
        );

        void expectChoiceContrast(KidsChoice choice) {
          final button = tester.widget<OutlinedButton>(
            find.byKey(ValueKey('learning-choice-${choice.telugu}')),
          );
          for (final states in [
            <WidgetState>{},
            {WidgetState.disabled},
          ]) {
            final colors = [
              button.style!.foregroundColor!.resolve(states)!,
              button.style!.backgroundColor!.resolve(states)!,
            ];
            final luminances =
                colors.map((color) => color.computeLuminance()).toList()
                  ..sort();
            expect(
              (luminances.last + 0.05) / (luminances.first + 0.05),
              greaterThanOrEqualTo(4.5),
            );
          }
        }

        for (final choice in session.question.choices) {
          expectChoiceContrast(choice);
          final button = find.byKey(
            ValueKey('learning-choice-${choice.telugu}'),
          );
          expect(tester.getSize(button).height, greaterThanOrEqualTo(64));
          expect(tester.getRect(button).bottom, lessThanOrEqualTo(844));
          expect(
            tester
                .widget<Icon>(
                  find.byKey(
                    ValueKey('learning-choice-status-${choice.telugu}'),
                  ),
                )
                .icon,
            Icons.circle_outlined,
          );
        }
        final wrong = session.question.choices.firstWhere(
          (choice) => choice.telugu != session.question.answer,
        );
        await _tap(
          tester,
          find.byKey(ValueKey('learning-choice-${wrong.telugu}')),
        );
        expect(find.byKey(const ValueKey('learning-retry')), findsOneWidget);
        expect(
          tester
              .widget<Icon>(
                find.byKey(ValueKey('learning-choice-status-${wrong.telugu}')),
              )
              .icon,
          Icons.refresh_rounded,
        );
        expectChoiceContrast(wrong);
        final answer = session.question.choices.firstWhere(
          (choice) => choice.telugu == session.question.answer,
        );
        await _tap(
          tester,
          find.byKey(ValueKey('learning-choice-${answer.telugu}')),
        );
        expect(find.byKey(const ValueKey('learning-correct')), findsOneWidget);
        expect(
          tester
              .widget<Icon>(
                find.byKey(ValueKey('learning-choice-status-${answer.telugu}')),
              )
              .icon,
          Icons.check_rounded,
        );
        final correctButton = tester.widget<OutlinedButton>(
          find.byKey(ValueKey('learning-choice-${answer.telugu}')),
        );
        expect(correctButton.onPressed, isNull);
        expect(
          correctButton.style!.backgroundColor!.resolve({WidgetState.disabled}),
          dark ? AppColors.darkSuccessBackground : AppColors.successBackground,
        );
        final feedback = tester.widget<Container>(
          find.byKey(const ValueKey('learning-correct')),
        );
        expect(
          (feedback.decoration! as BoxDecoration).color,
          dark ? AppColors.darkSuccessBackground : AppColors.successBackground,
        );
        for (final choice in session.question.choices) {
          expectChoiceContrast(choice);
        }
        expect(session.score, 1);
        await _tap(tester, find.byKey(const ValueKey('learning-next')));
        expect(session.index, 1);
        expect(session.answerState, KidsAnswerState.ready);
        expect(find.byKey(const ValueKey('learning-correct')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'English Helper switches in Settings and updates the open activity',
    (tester) async {
      final settings = AppSettingsController();
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        _host(KidsLearningScreen(onBack: () {}), settings),
      );
      await _tap(tester, find.byTooltip('సెట్టింగ్స్'));
      expect(find.byType(SettingsScreen), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('english-helper-setting')));
      expect(settings.englishHelper, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('kids-activity-pictures')));
      expect(find.text('What is this?'), findsOneWidget);
      expect(find.text('ఇది ఏమిటి?'), findsOneWidget);
      expect(find.text('Mango'), findsOneWidget);
      expect(find.text('మామిడి'), findsOneWidget);
      settings.setEnglishHelper(false);
      await tester.pumpAndSettle();
      expect(find.text('Mango'), findsNothing);
      expect(find.text('మామిడి'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'in-round English Helper shows the letter prompt and choices without restarting',
    (tester) async {
      final settings = AppSettingsController();
      final session = KidsActivitySession(
        activities.firstWhere(
          (activity) => activity.englishTitle == 'Food letter friends',
        ),
        () {},
      );
      addTearDown(settings.dispose);
      addTearDown(session.dispose);
      await tester.pumpWidget(
        _host(KidsActivityScreen(session: session), settings),
      );
      await tester.pumpAndSettle();

      final toggle = find.byKey(const ValueKey('learning-english-helper'));
      const prompt = 'Which word begins with this letter?';
      final wrong = session.choices.firstWhere(
        (choice) => choice.telugu != session.question.answer,
      );
      await _tap(
        tester,
        find.byKey(ValueKey('learning-choice-${wrong.telugu}')),
      );
      expect(find.text(prompt), findsNothing);

      await _tap(tester, toggle);
      expect(settings.englishHelper, isTrue);
      expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
      expect(find.text(prompt), findsOneWidget);
      expect(find.text('Tomato'), findsOneWidget);
      expect(find.text('ట'), findsOneWidget);
      expect(session.answerState, KidsAnswerState.incorrect);
      expect(session.index, 0);

      await _tap(tester, toggle);
      expect(settings.englishHelper, isFalse);
      expect(find.text(prompt), findsNothing);
      expect(find.text('Tomato'), findsNothing);
      expect(session.answerState, KidsAnswerState.incorrect);
    },
  );

  testWidgets(
    'picture retry, completion, restart and dashboard star are real',
    (tester) async {
      final settings = AppSettingsController();
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        _host(KidsLearningScreen(onBack: () {}), settings),
      );
      await _tap(tester, find.byKey(const ValueKey('kids-activity-pictures')));
      await _tap(tester, find.byKey(const ValueKey('learning-choice-జామ')));
      expect(find.byKey(const ValueKey('learning-retry')), findsOneWidget);
      expect(find.byKey(const ValueKey('learning-next')), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('learning-choice-మామిడి')));
      expect(find.byKey(const ValueKey('learning-correct')), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('learning-next')));
      expect(find.text('ప్రశ్న 2 / 5'), findsOneWidget);
      for (final question in activities.first.questions.skip(1)) {
        await _tap(
          tester,
          find.byKey(ValueKey('learning-choice-${question.answer}')),
        );
        await _tap(tester, find.byKey(const ValueKey('learning-next')));
      }
      expect(
        find.byKey(const ValueKey('learning-completion-heading')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const ValueKey('learning-restart')));
      expect(find.text('ప్రశ్న 1 / 5'), findsOneWidget);
      await _tap(tester, find.byTooltip('ఆటలకు వెళ్లు'));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('kids-stars'))).data,
        '1',
      );
      final featured = find.byKey(const ValueKey('kids-trail-featured'));
      expect(
        find.descendant(
          of: featured,
          matching: find.byKey(const ValueKey('kids-activity-letters')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('kids-activity-pictures')),
          matching: find.byIcon(Icons.star_rounded),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const ValueKey('kids-activity-pictures')));
      expect(find.text('ప్రశ్న 1 / 5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final type in [KidsActivityType.completion, KidsActivityType.meaning]) {
    testWidgets(
      '$type requires a choice and resets validation for each question',
      (tester) async {
        final settings = AppSettingsController();
        final session = KidsActivitySession(
          activities.firstWhere((activity) => activity.type == type),
          () {},
        );
        addTearDown(settings.dispose);
        addTearDown(session.dispose);
        await tester.pumpWidget(
          _host(KidsActivityScreen(session: session), settings),
        );
        await tester.pumpAndSettle();
        final check = find.byKey(const ValueKey('learning-check'));
        expect(tester.widget<FilledButton>(check).onPressed, isNull);
        await _tap(tester, check);
        expect(find.byKey(const ValueKey('learning-retry')), findsNothing);
        final wrong = session.question.choices.firstWhere(
          (choice) => choice.telugu != session.question.answer,
        );
        await _tap(
          tester,
          find.byKey(ValueKey('learning-choice-${wrong.telugu}')),
        );
        final staleCheck = tester.widget<FilledButton>(check).onPressed!;
        session.clearAttempt();
        staleCheck();
        await tester.pumpAndSettle();
        expect(session.answerState, KidsAnswerState.ready);
        expect(tester.widget<FilledButton>(check).onPressed, isNull);
        await _tap(
          tester,
          find.byKey(ValueKey('learning-choice-${wrong.telugu}')),
        );
        await _tap(tester, check);
        expect(find.byKey(const ValueKey('learning-retry')), findsOneWidget);
        await _tap(
          tester,
          find.byKey(ValueKey('learning-choice-${session.question.answer}')),
        );
        expect(find.byKey(const ValueKey('learning-retry')), findsNothing);
        await _tap(tester, check);
        expect(session.score, 1);
        await _tap(tester, find.byKey(const ValueKey('learning-next')));
        expect(session.index, 1);
        expect(tester.widget<FilledButton>(check).onPressed, isNull);
        expect(find.byKey(const ValueKey('learning-retry')), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'builder exposes undo, reset, correct full sequence and no partial validation',
    (tester) async {
      final settings = AppSettingsController();
      final session = KidsActivitySession(
        activities.firstWhere((a) => a.id == 'builder'),
        () {},
      );
      addTearDown(settings.dispose);
      addTearDown(session.dispose);
      await tester.pumpWidget(
        _host(KidsActivityScreen(session: session), settings),
      );
      await _tap(tester, find.byKey(const ValueKey('learning-tile-2')));
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('learning-check')))
            .onPressed,
        isNull,
      );
      await _tap(tester, find.byKey(const ValueKey('learning-check')));
      expect(find.byKey(const ValueKey('learning-retry')), findsNothing);
      expect(session.answerState, KidsAnswerState.ready);
      expect(session.score, 0);
      await _tap(tester, find.byKey(const ValueKey('learning-undo')));
      expect(session.selectedTiles, isEmpty);
      await _tap(tester, find.byKey(const ValueKey('learning-tile-0')));
      await _tap(tester, find.byKey(const ValueKey('learning-clear')));
      expect(session.selectedTiles, isEmpty);
      for (final i in [2, 0, 1]) {
        await _tap(tester, find.byKey(ValueKey('learning-tile-$i')));
      }
      final check = find.byKey(const ValueKey('learning-check'));
      expect(tester.widget<FilledButton>(check).onPressed, isNotNull);
      tester
          .widget<InputChip>(find.byKey(const ValueKey('learning-selected-1')))
          .onDeleted!();
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      await _tap(tester, check);
      expect(find.byKey(const ValueKey('learning-retry')), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('learning-tile-1')));
      await _tap(tester, find.byKey(const ValueKey('learning-undo')));
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      await _tap(tester, find.byKey(const ValueKey('learning-tile-1')));
      await _tap(tester, find.byKey(const ValueKey('learning-check')));
      expect(session.score, 1);
      expect(find.byKey(const ValueKey('learning-correct')), findsOneWidget);
      session.restart();
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(check).onPressed, isNull);
      expect(find.byKey(const ValueKey('learning-correct')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'vibrant builder controls stay readable and usable with large text, dark=$dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final settings = AppSettingsController();
        final session = KidsActivitySession(
          activities.firstWhere((activity) => activity.id == 'builder'),
          () {},
        );
        addTearDown(settings.dispose);
        addTearDown(session.dispose);
        await tester.pumpWidget(
          _host(
            KidsActivityScreen(session: session),
            settings,
            dark: dark,
            appScale: 1.4,
            systemScale: 3.2,
          ),
        );
        final undo = find.byKey(const ValueKey('learning-undo'));
        final reset = find.byKey(const ValueKey('learning-clear'));
        expect(tester.widget<FilledButton>(undo).onPressed, isNull);
        session.selectTile(2);
        await tester.pumpAndSettle();
        for (final finder in [undo, reset]) {
          await Scrollable.ensureVisible(
            tester.element(finder),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          final size = tester.getSize(finder);
          expect(size.width, inInclusiveRange(48, 320));
          expect(size.height, greaterThanOrEqualTo(48));
          expect(finder.hitTestable(), findsOneWidget);
          final style = tester.widget<FilledButton>(finder).style!;
          final label = tester.widget<PremiumTeluguText>(
            find.descendant(
              of: finder,
              matching: find.byType(PremiumTeluguText),
            ),
          );
          final textColor = label.style!.color!;
          expect(textColor, style.foregroundColor!.resolve({}));
          for (final states in [
            <WidgetState>{},
            {WidgetState.pressed},
            {WidgetState.focused},
          ]) {
            final overlay = states.isEmpty
                ? Colors.transparent
                : style.overlayColor!.resolve(states)!;
            final foreground = textColor.computeLuminance();
            final background = Color.alphaBlend(
              overlay,
              style.backgroundColor!.resolve(states)!,
            ).computeLuminance();
            final lighter = foreground > background ? foreground : background;
            final darker = foreground < background ? foreground : background;
            expect(
              (lighter + 0.05) / (darker + 0.05),
              greaterThanOrEqualTo(4.5),
            );
          }
        }
        await _tap(tester, undo);
        expect(session.selectedTiles, isEmpty);
        await _tap(tester, find.byKey(const ValueKey('learning-tile-0')));
        await _tap(tester, reset);
        expect(session.selectedTiles, isEmpty);
        for (final index in [2, 0, 1]) {
          session.selectTile(index);
        }
        session.check();
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(undo).onPressed, isNull);
        expect(tester.widget<FilledButton>(reset).onPressed, isNull);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'meaning helper does not reveal target meaning before an answer',
    (tester) async {
      final settings = AppSettingsController()..setEnglishHelper(true);
      final session = KidsActivitySession(
        activities.firstWhere((a) => a.id == 'meanings'),
        () {},
      );
      addTearDown(settings.dispose);
      addTearDown(session.dispose);
      await tester.pumpWidget(
        _host(KidsActivityScreen(session: session), settings),
      );
      await tester.pumpAndSettle();
      expect(find.text('Which word has a similar meaning?'), findsOneWidget);
      expect(find.text('ధైర్యం'), findsOneWidget);
      expect(
        find.text('Courage means facing something without fear.'),
        findsNothing,
      );
      await _tap(tester, find.byKey(const ValueKey('learning-choice-సాహసం')));
      await _tap(tester, find.byKey(const ValueKey('learning-check')));
      expect(
        find.text('Courage means facing something without fear.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Home and bottom navigation retain category and activity progress',
    (tester) async {
      await pumpReturningUserApp(tester);
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('nav-learn')));
      await _tap(tester, find.byKey(const ValueKey('kids-category-explorers')));
      await _tap(
        tester,
        find.byKey(const ValueKey('kids-activity-completion-0')),
      );
      await _tap(tester, find.byKey(const ValueKey('learning-choice-లం')));
      await _tap(tester, find.byKey(const ValueKey('learning-check')));
      await _tap(tester, find.byTooltip('ఆటలకు వెళ్లు'));
      await _tap(tester, find.byTooltip('హోమ్‌కు వెళ్లు'));
      expect(find.text('Classic Padakeli'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('nav-learn')));
      final badge = tester.widget<Semantics>(
        find.byKey(const ValueKey('kids-category-explorers')),
      );
      expect(badge.properties.selected, isTrue);
      await _tap(
        tester,
        find.byKey(const ValueKey('kids-activity-completion-0')),
      );
      expect(find.byKey(const ValueKey('learning-correct')), findsOneWidget);
      expect(find.text('కమలం'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final helper in [false, true]) {
    testWidgets('Kids answer popup follows English Helper=$helper', (
      tester,
    ) async {
      final settings = AppSettingsController()..setEnglishHelper(helper);
      final session = KidsActivitySession(
        activities.firstWhere((activity) => activity.id == 'letters-4'),
        () {},
      );
      addTearDown(settings.dispose);
      addTearDown(session.dispose);
      await tester.pumpWidget(
        _host(
          KidsActivityScreen(session: session),
          settings,
          reducedMotion: false,
        ),
      );
      await tester.pumpAndSettle();
      final choice = find.byKey(
        ValueKey('learning-choice-${session.question.answer}'),
      );
      await Scrollable.ensureVisible(tester.element(choice), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        find.byKey(const ValueKey('answer-celebration-popup')),
        findsOneWidget,
      );
      expect(find.text('శభాష్!'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('answer-celebration-english')),
        helper ? findsOneWidget : findsNothing,
      );
      expect(find.text('Well done!'), helper ? findsWidgets : findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Well done!'), helper ? findsOneWidget : findsNothing);
      expect(find.text('శభాష్! చాలా బాగా చేశావు!'), findsOneWidget);
      expect(find.text('తరువాతి ప్రశ్న'), findsOneWidget);
      expect(
        find.text('Next question'),
        helper ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  // Owner decision (Phase 4D): Kids/Practice controls are Telugu-only while
  // English Helper is off and bilingual while it is on. The helper switch
  // itself stays bilingual so English can always be turned back on.
  for (final helper in [false, true]) {
    testWidgets('activity controls follow English Helper=$helper', (
      tester,
    ) async {
      final settings = AppSettingsController()..setEnglishHelper(helper);
      addTearDown(settings.dispose);
      final english = helper ? findsOneWidget : findsNothing;
      String tip(String telugu, String en) => helper ? '$telugu / $en' : telugu;
      var nextActions = 0;
      for (final type in KidsActivityType.values) {
        final session = KidsActivitySession(
          activities.firstWhere((activity) => activity.type == type),
          () {},
        );
        await tester.pumpWidget(
          _host(
            KidsActivityScreen(session: session, onNext: () => nextActions++),
            settings,
          ),
        );
        await tester.pumpAndSettle();
        expect(settings.englishHelper, helper);
        expect(find.text('ఆటలకు వెళ్లు'), findsOneWidget);
        expect(find.text('Return to activities'), english);
        expect(
          find.byTooltip(tip('ఆటలకు వెళ్లు', 'Return to activities')),
          findsOneWidget,
        );
        expect(
          find.byTooltip(tip('మళ్లీ మొదలుపెట్టు', 'Restart activity')),
          findsOneWidget,
        );
        expect(
          find.byTooltip(
            helper
                ? 'ఇంగ్లీష్ సహాయం దాచు / Hide English help'
                : 'ఇంగ్లీష్ సహాయం చూపు / Show English help',
          ),
          findsOneWidget,
        );
        if (type != KidsActivityType.picture &&
            type != KidsActivityType.letter) {
          expect(find.text('సరిచూడు'), findsOneWidget);
          expect(find.text('Check answer'), english);
        }
        if (type == KidsActivityType.builder) {
          expect(find.text('చివరిది తీసేయి'), findsOneWidget);
          expect(find.text('Undo last tile'), english);
          expect(find.text('మళ్లీ అమర్చు'), findsOneWidget);
          expect(find.text('Reset attempt'), english);
        }
        if (type == KidsActivityType.picture) {
          expect(find.text('What is this?'), english);
          expect(find.text('Mango'), english);
        }
        _completeSession(session);
        await tester.pumpAndSettle();
        final semantics = tester.ensureSemantics();
        final heading = tester
            .getSemantics(
              find.byKey(const ValueKey('learning-completion-heading')),
            )
            .getSemanticsData()
            .label;
        expect(heading, contains('శభాష్! ఆట పూర్తయింది.'));
        expect(heading.contains('Activity completed'), helper);
        semantics.dispose();
        for (final (telugu, en) in [
          ('తరువాతి ఆట', 'Next activity'),
          ('మళ్లీ', 'Play again'),
          ('దారి', 'Back to trail'),
        ]) {
          expect(find.text(telugu), findsOneWidget);
          expect(find.text(en), english);
        }
        await _tap(tester, find.text('తరువాతి ఆట'));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        session.dispose();
      }
      expect(nextActions, KidsActivityType.values.length);
    });
  }

  testWidgets(
    'Kids dashboard tooltips and trail labels follow English Helper',
    (tester) async {
      final settings = AppSettingsController();
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        _host(KidsLearningScreen(onBack: () {}), settings),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('హోమ్‌కు వెళ్లు'), findsOneWidget);
      expect(find.byTooltip('సెట్టింగ్స్'), findsOneWidget);
      expect(find.text('Adventure trail'), findsNothing);
      expect(find.text('ఆటల దారి'), findsOneWidget);
      settings.setEnglishHelper(true);
      await tester.pumpAndSettle();
      expect(find.byTooltip('హోమ్‌కు వెళ్లు / Back to Home'), findsOneWidget);
      expect(find.byTooltip('సెట్టింగ్స్ / Settings'), findsOneWidget);
      expect(find.text('Adventure trail'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final (width, height, scale, appScale) in [
    (320.0, 568.0, 1.0, 1.0),
    (390.0, 844.0, 1.0, 1.0),
    (800.0, 1024.0, 1.0, 1.0),
    (320.0, 568.0, 3.2, 1.4),
  ]) {
    for (final dark in [false, true]) {
      testWidgets(
        'all Kids surfaces fit $width x $height scale=$scale dark=$dark',
        (tester) async {
          tester.view.physicalSize = Size(width, height);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final settings = AppSettingsController()..setEnglishHelper(true);
          addTearDown(settings.dispose);
          await tester.pumpWidget(
            _host(
              KidsLearningScreen(onBack: () {}),
              settings,
              dark: dark,
              systemScale: scale,
              appScale: appScale,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final ageBadges = [
            for (final category in LearningCategory.values)
              tester.getRect(
                find.byKey(ValueKey('kids-category-${category.name}')),
              ),
          ];
          for (final badge in ageBadges) {
            expect(badge.width, greaterThanOrEqualTo(48));
            expect(badge.height, greaterThanOrEqualTo(48));
            expect(badge.right, lessThanOrEqualTo(width - 16));
          }
          if (scale == 1.0) {
            expect(ageBadges.map((badge) => badge.top).toSet(), hasLength(1));
          } else {
            expect(ageBadges.map((badge) => badge.top).toSet(), hasLength(3));
          }
          await tester.ensureVisible(find.byKey(const ValueKey('kids-legacy')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (final type in KidsActivityType.values) {
            final session = KidsActivitySession(
              activities.firstWhere((a) => a.type == type),
              () {},
            );
            await tester.pumpWidget(
              _host(
                KidsActivityScreen(session: session),
                settings,
                dark: dark,
                systemScale: scale,
                appScale: appScale,
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$type initial layout',
            );
            final target = type == KidsActivityType.builder
                ? find.byKey(const ValueKey('learning-tile-0'))
                : find.byKey(
                    ValueKey(
                      'learning-choice-${session.question.choices.first.telugu}',
                    ),
                  );
            await _tap(tester, target);
            if (type == KidsActivityType.builder) {
              expect(session.selectedTiles, [0]);
            } else {
              expect(session.choice, session.question.choices.first.telugu);
            }
            expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
            expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
            expect(tester.takeException(), isNull, reason: '$type controls');
            session.restart();
            _completeSession(session);
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$type completion layout',
            );
            await _tap(tester, find.byKey(const ValueKey('learning-restart')));
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            session.dispose();
          }
        },
      );
    }
  }
}
