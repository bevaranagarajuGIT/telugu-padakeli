import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/app/navigation/app_shell.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/features/culture/culture_screen.dart';
import 'package:telugu_padakeli/features/writing/writing_screen.dart';
import 'package:telugu_padakeli/services/learning_store.dart';

Finder _key(String name) => find.byKey(ValueKey(name));

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = _key(key);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
  await tester.tap(finder);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _mount(
  WidgetTester tester, {
  Widget screen = const AppShell(),
  Size size = const Size(390, 844),
  double scale = 1,
  bool englishHelper = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.reset);

  final store = MemoryLearningStore();
  final progress = LearningProgress(store, autoSave: false);
  addTearDown(progress.dispose);
  await progress.load();
  progress.saveSession('existing-kids-game', {'step': 2});
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              AppSettingsController()..setEnglishHelper(englishHelper),
        ),
        ChangeNotifierProvider.value(value: progress),
      ],
      child: MaterialApp(
        theme: AppTheme.light(1),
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, file) in [
      ('TeluguPremium', 'NotoSansTelugu'),
      ('Roboto', 'Roboto'),
    ]) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        loader.addFont(rootBundle.load('assets/fonts/$file-$weight.ttf'));
      }
      await loader.load();
    }
  });

  testWidgets('build flags expose only the intended destinations', (
    tester,
  ) async {
    const expectsWriting =
        String.fromEnvironment('ENABLE_AKSHARA_WRITING') != 'false';
    const expectsCulture =
        String.fromEnvironment('ENABLE_TELUGU_CULTURE') != 'false';
    await _mount(tester);
    expect(
      _key('home-writing'),
      expectsWriting ? findsOneWidget : findsNothing,
    );
    expect(
      _key('home-culture'),
      expectsCulture ? findsOneWidget : findsNothing,
    );
    final tabs = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(
      tabs.destinations.map(
        (widget) => (widget as NavigationDestination).label,
      ),
      ['Home', 'Classic', 'Learn', if (expectsWriting) 'Writing', 'Progress'],
    );
    if (expectsWriting) {
      await _tap(tester, 'home-writing');
      final writing = tester.element(find.byType(WritingScreen));
      await _tap(tester, 'nav-learn');
      await _tap(tester, 'nav-writing');
      expect(tester.element(find.byType(WritingScreen)), same(writing));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_key('home-resume'), findsOneWidget);
    }
    if (expectsCulture) {
      await _tap(tester, 'home-culture');
      expect(find.byType(CultureScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CultureScreen), findsNothing);
    }
    expect(tester.takeException(), isNull);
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
      testWidgets('Home and Culture $size at $scale in both language modes', (
        tester,
      ) async {
        await _mount(
          tester,
          size: size,
          scale: scale,
          screen: const AppShell(cultureEnabled: true),
        );
        final settings = tester
            .element(find.byType(AppShell))
            .read<AppSettingsController>();
        for (final helper in [false, true]) {
          settings.setEnglishHelper(helper);
          final resume = _key('home-resume');
          await tester.ensureVisible(resume);
          await tester.pumpAndSettle();
          expect(resume.hitTestable(), findsOneWidget);
          expect(tester.getSize(resume).shortestSide, greaterThanOrEqualTo(48));
          final telugu = find.descendant(
            of: resume,
            matching: find.text('కొనసాగించండి'),
          );
          final paragraph = tester.renderObject<RenderParagraph>(telugu);
          expect(
            paragraph.size.height,
            closeTo(paragraph.getMaxIntrinsicHeight(double.infinity), 0.5),
          );
          expect(
            find.descendant(of: resume, matching: find.text('Resume learning')),
            findsOneWidget,
          );
        }

        await _tap(tester, 'home-culture');
        await _tap(tester, 'culture-topic-weekdays');
        final name = _key('culture-current-name');
        expect(tester.widget<Text>(name).data, 'ఆదివారం');
        void expectVisibleName() {
          final scroll = tester.getRect(_key('culture-scroll'));
          final heading = tester.getRect(name);
          expect(heading.top, greaterThanOrEqualTo(scroll.top));
          expect(heading.bottom, lessThanOrEqualTo(scroll.bottom));
        }

        final compactLarge = size == const Size(320, 568) && scale == 2;
        if (compactLarge) expectVisibleName();
        final menu = _key('culture-language-menu');
        if (menu.evaluate().isNotEmpty) {
          await _tap(tester, 'culture-language-menu');
        }
        await _tap(tester, 'culture-language-telugu');
        await _tap(tester, 'culture-next');
        expect(tester.widget<Text>(name).data, 'సోమవారం');
        if (compactLarge) expectVisibleName();
        final previous = _key('culture-previous');
        expect(tester.getSize(previous).shortestSide, greaterThanOrEqualTo(48));
        await _tap(tester, 'culture-previous');
        expect(tester.widget<Text>(name).data, 'ఆదివారం');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
