import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/app/navigation/app_shell.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/features/culture/culture_artwork.dart';
import 'package:telugu_padakeli/features/culture/culture_content.dart';
import 'package:telugu_padakeli/features/culture/culture_screen.dart';
import 'package:telugu_padakeli/services/learning_store.dart';

Future<void> mount(
  WidgetTester tester, {
  Widget screen = const CultureScreen(),
  Size size = const Size(390, 844),
  double scale = 1,
  bool dark = false,
  LearningProgress? progress,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsController()),
        if (progress != null) ChangeNotifierProvider.value(value: progress),
      ],
      child: MaterialApp(
        theme: dark ? AppTheme.dark(1) : AppTheme.light(1),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

String? currentName(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey('culture-current-name')))
    .data;

void main() {
  for (final width in [320.0, 390.0, 1024.0]) {
    testWidgets('Culture offers direct language switching at $width', (
      tester,
    ) async {
      await mount(tester, size: Size(width, 844));
      expect(find.byKey(const ValueKey('culture-language-menu')), findsNothing);
      for (final language in ['telugu', 'english']) {
        final button = find.byKey(ValueKey('culture-language-$language'));
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(48));
        await tap(tester, 'culture-language-$language');
        expect(
          find.text(
            language == 'telugu'
                ? 'మన కాలాన్ని తెలుగులో తెలుసుకుందాం'
                : 'A little Telugu, every day',
          ),
          findsOneWidget,
        );
      }
    });
  }

  for (final scale in [1.3, 2.0]) {
    testWidgets('Culture language menu remains usable at text scale $scale', (
      tester,
    ) async {
      await mount(tester, size: const Size(320, 568), scale: scale, dark: true);
      await tap(tester, 'culture-language-menu');
      await tap(tester, 'culture-language-telugu');
      expect(find.text('మన కాలాన్ని తెలుగులో తెలుసుకుందాం'), findsOneWidget);
      await tap(tester, 'culture-topic-months');
      await tap(tester, 'culture-language-menu');
      await tap(tester, 'culture-language-english');
      expect(currentName(tester), 'చైత్రం');
      expect(find.text('Jump to a name'), findsOneWidget);
    });
  }

  for (final width in [320.0, 390.0, 1024.0]) {
    testWidgets('Culture Home emblem keeps its proportions at $width', (
      tester,
    ) async {
      final progress = LearningProgress(MemoryLearningStore(), autoSave: false);
      addTearDown(progress.dispose);
      await progress.load();
      await mount(
        tester,
        screen: const AppShell(cultureEnabled: true),
        size: Size(width, 844),
        progress: progress,
      );
      final painting = find.descendant(
        of: find.byType(CultureHomeArtwork),
        matching: find.byType(CustomPaint),
      );
      final size = tester.getSize(painting);
      expect(size.width, closeTo(size.height * 1.8, 0.01));
      expect(size.height, 104);
      expect(tester.takeException(), isNull);
      await tap(tester, 'home-culture');
      expect(find.byType(CultureScreen), findsOneWidget);
    });
  }

  for (final (topic, count, first, last) in [
    (CultureTopic.weekdays, 7, 'ఆదివారం', 'శనివారం'),
    (CultureTopic.months, 12, 'చైత్రం', 'ఫాల్గుణం'),
    (CultureTopic.seasons, 6, 'వసంత ఋతువు', 'శిశిర ఋతువు'),
  ]) {
    testWidgets('${topic.name}: explore every name and return to categories', (
      tester,
    ) async {
      await mount(tester);
      await tap(tester, 'culture-topic-${topic.name}');
      expect(currentName(tester), first);
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('culture-previous')),
            )
            .onPressed,
        isNull,
      );
      final visited = <String?>[currentName(tester)];
      for (var index = 1; index < count; index++) {
        await tap(tester, 'culture-next');
        visited.add(currentName(tester));
      }
      expect(visited.toSet().length, count);
      expect(currentName(tester), last);
      expect(find.text('Categories'), findsOneWidget);
      await tap(tester, 'culture-previous');
      expect(currentName(tester), visited[count - 2]);
      await tap(tester, 'culture-next');
      await tap(tester, 'culture-next');
      expect(
        find.byKey(const ValueKey('culture-topic-weekdays')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('culture-current-name')), findsNothing);
    });
  }

  testWidgets(
    'language and direct picker retain selection; system Back returns to hub',
    (tester) async {
      await mount(tester);
      final settings = tester
          .element(find.byType(CultureScreen))
          .read<AppSettingsController>();
      final originalHelper = settings.englishHelper;
      await tap(tester, 'culture-topic-seasons');
      await tap(tester, 'culture-entry-5');
      expect(currentName(tester), 'శిశిర ఋతువు');
      expect(
        find.text('Magha and Phalguna belong to this season.'),
        findsOneWidget,
      );
      await tap(tester, 'culture-language-telugu');
      expect(currentName(tester), 'శిశిర ఋతువు');
      expect(find.text('మాఘం, ఫాల్గుణం మాసాలు.'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(tester, 'culture-topic-months');
      expect(currentName(tester), 'చైత్రం');
      expect(find.text('వసంత ఋతువులోని మాసం.'), findsOneWidget);
      await tap(tester, 'culture-entry-11');
      expect(find.text('శిశిర ఋతువులోని మాసం.'), findsOneWidget);
      await tap(tester, 'culture-language-english');
      expect(currentName(tester), 'ఫాల్గుణం');
      expect(find.text('Jump to a name'), findsOneWidget);
      expect(settings.englishHelper, originalHelper);
    },
  );

  for (final (size, scale, dark) in [
    (const Size(320, 568), 2.0, false),
    (const Size(320, 568), 2.0, true),
    (const Size(844, 390), 1.0, false),
    (const Size(1024, 768), 1.0, true),
  ]) {
    testWidgets('readable navigation at $size, scale=$scale, dark=$dark', (
      tester,
    ) async {
      await mount(tester, size: size, scale: scale, dark: dark);
      expect(tester.takeException(), isNull);
      for (final topic in CultureTopic.values) {
        await tap(tester, 'culture-topic-${topic.name}');
        await tap(tester, 'culture-entry-${topic.entries.length - 1}');
        expect(currentName(tester), topic.entries.last.telugu);
        for (final key in ['culture-previous', 'culture-next']) {
          final rect = tester.getRect(find.byKey(ValueKey(key)));
          expect(rect.height, greaterThanOrEqualTo(48));
          expect(rect.bottom, lessThanOrEqualTo(size.height));
        }
        await tap(tester, 'culture-next');
      }
    });
  }

  testWidgets(
    'Home flag and routed activity preserve saved play and navigation',
    (tester) async {
      final store = MemoryLearningStore();
      final progress = LearningProgress(store, autoSave: false);
      addTearDown(progress.dispose);
      await progress.load();
      progress.saveSession('existing-kids-game', {'step': 2});
      await progress.flush();
      final before = store.value;
      await mount(
        tester,
        screen: const AppShell(cultureEnabled: false),
        progress: progress,
      );
      expect(find.byKey(const ValueKey('home-culture')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await mount(
        tester,
        screen: const AppShell(cultureEnabled: true, writingEnabled: true),
        progress: progress,
      );
      expect(
        tester
            .widget<NavigationBar>(find.byType(NavigationBar))
            .destinations
            .length,
        5,
      );
      await tap(tester, 'home-culture');
      expect(find.byType(CultureScreen), findsOneWidget);
      await tap(tester, 'culture-topic-months');
      await tap(tester, 'culture-entry-11');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('culture-topic-weekdays')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CultureScreen), findsNothing);
      expect(find.byKey(const ValueKey('home-writing')), findsOneWidget);
      await progress.flush();
      expect(store.value, before);
      expect(find.byKey(const ValueKey('home-resume')), findsOneWidget);
    },
  );

  testWidgets('Culture keeps the bottom tabs visible and usable', (
    tester,
  ) async {
    final progress = LearningProgress(MemoryLearningStore(), autoSave: false);
    addTearDown(progress.dispose);
    await progress.load();
    await mount(
      tester,
      screen: const AppShell(cultureEnabled: true, writingEnabled: true),
      progress: progress,
    );
    await tap(tester, 'home-culture');
    await tap(tester, 'culture-topic-months');
    expect(
      find.byKey(const ValueKey('nav-home')).hitTestable(),
      findsOneWidget,
    );
    final previous = tester.getRect(
      find.byKey(const ValueKey('culture-previous')),
    );
    final tabs = tester.getRect(find.byType(NavigationBar));
    expect(previous.bottom, lessThanOrEqualTo(tabs.top));

    await tap(tester, 'nav-learn');
    expect(find.byType(CultureScreen), findsNothing);
    await tap(tester, 'nav-home');
    expect(find.byKey(const ValueKey('home-culture')), findsOneWidget);

    await tap(tester, 'home-culture');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CultureScreen), findsNothing);
    expect(find.byKey(const ValueKey('home-culture')), findsOneWidget);
  });
}
