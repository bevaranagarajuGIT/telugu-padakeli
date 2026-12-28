import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/app/navigation/app_shell.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/features/writing/writing_canvas.dart';
import 'package:telugu_padakeli/features/writing/writing_letters.dart';
import 'package:telugu_padakeli/features/writing/writing_screen.dart';
import 'package:telugu_padakeli/services/learning_store.dart';
import 'package:telugu_padakeli/shared/widgets/bottom_navigation.dart';
import 'package:telugu_padakeli/shared/widgets/feature_card.dart';

Future<void> _mount(
  WidgetTester tester, {
  Widget screen = const WritingScreen(),
  Size size = const Size(390, 844),
  double scale = 1,
  bool dark = false,
  EdgeInsets padding = EdgeInsets.zero,
  LearningProgress? progress,
  bool startPractice = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        if (progress != null) ChangeNotifierProvider.value(value: progress),
        ChangeNotifierProvider(create: (_) => AppSettingsController()),
      ],
      child: MaterialApp(
        theme: dark ? AppTheme.dark(1.4) : AppTheme.light(1),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
            padding: padding,
            viewPadding: padding,
          ),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (startPractice && screen is WritingScreen) {
    await _choose(tester, 'vowel-a');
  }
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      240,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('writing-letter-picker')),
        matching: find.byType(Scrollable),
      ),
    );
  }
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _draw(WidgetTester tester) async {
  final target = find.byType(WritingCanvas);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  final center = tester.getCenter(target);
  final gesture = await tester.startGesture(center - const Offset(40, 30));
  await gesture.moveTo(center + const Offset(35, 40));
  await gesture.up();
  await tester.pump();
}

WritingCanvas _canvas(WidgetTester tester) =>
    tester.widget<WritingCanvas>(find.byType(WritingCanvas));

Future<List<int>> _paperPixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.descendant(
      of: find.byType(WritingCanvas),
      matching: find.byType(RepaintBoundary),
    ),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final data = await image.toByteData();
      expect(data, isNotNull);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

Future<void> _choose(WidgetTester tester, String id) async {
  List<WritingCollection>? pathFor(List<WritingCollection> collections) {
    for (final collection in collections) {
      if (collection.letters.any((letter) => letter.id == id)) {
        return [collection];
      }
      final nested = pathFor(collection.children);
      if (nested != null) return [collection, ...nested];
    }
    return null;
  }

  final path = pathFor(writingCollections)!;
  final categories = find.byKey(const ValueKey('writing-all-categories'));
  if (categories.evaluate().isNotEmpty) await _tap(tester, categories);
  final guninthalu = path.first.group == WritingLetterGroup.guninthalu;
  for (final collection in guninthalu ? path.take(path.length - 1) : path) {
    await _tap(
      tester,
      find.byKey(ValueKey('writing-collection-${collection.id}')),
    );
  }
  if (guninthalu) {
    await _tap(
      tester,
      find.byKey(ValueKey('writing-base-${path.last.letters.first.id}')),
    );
  }
  await _tap(tester, find.byKey(ValueKey('writing-$id')));
}

void main() {
  testWidgets(
    'Writing title and language switch share one compact header row',
    (tester) async {
      await _mount(tester, startPractice: false);
      final title = tester.getRect(find.text('Practice writing'));
      final language = tester.getRect(
        find.byKey(const ValueKey('writing-language-telugu')),
      );
      expect(language.left, greaterThan(title.right));
      expect(language.center.dy, closeTo(title.center.dy, 0.1));
      expect(tester.getSize(find.byType(AppBar)).height, 64);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('narrow practice keeps language and drawing tools reachable', (
    tester,
  ) async {
    await _mount(tester, size: const Size(320, 800));
    expect(find.text('Trace the letter with your finger.'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('writing-language-menu')));
    await _tap(tester, find.byKey(const ValueKey('writing-language-telugu')));
    expect(find.text('అక్షరం చూపు'), findsOneWidget);
    expect(find.byTooltip('రాత సాధన గురించి').hitTestable(), findsOneWidget);
    expect(
      find.byKey(const ValueKey('writing-all-categories')).hitTestable(),
      findsOneWidget,
    );
    expect(_canvas(tester).letter, 'అ');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Writing language follows navigation without changing app settings or ink',
    (tester) async {
      await _mount(tester, screen: const AppShell(writingEnabled: true));
      await _tap(tester, find.byKey(const ValueKey('nav-writing')));
      final settings = tester
          .element(find.byType(WritingScreen))
          .read<AppSettingsController>();
      final originalHelper = settings.englishHelper;
      await _tap(tester, find.byKey(const ValueKey('writing-language-telugu')));
      expect(find.text('రాయడం మొదలుపెడదాం'), findsOneWidget);
      expect(find.text('Choose a category to start.'), findsNothing);
      await _choose(tester, 'vowel-a');
      expect(find.text('అక్షరం చూపు'), findsOneWidget);
      expect(find.byTooltip('వెనక్కి తీసుకోండి'), findsOneWidget);
      await _draw(tester);
      final session = _canvas(tester).session;
      await _tap(
        tester,
        find.byKey(const ValueKey('writing-language-english')),
      );
      expect(find.text('Show letter'), findsOneWidget);
      expect(_canvas(tester).session, same(session));
      expect(session.strokes.length, 1);
      expect(find.byTooltip('Next letter'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('writing-language-telugu')));
      expect(find.byTooltip('తరువాతి అక్షరం'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('nav-home')));
      await _tap(tester, find.byKey(const ValueKey('nav-writing')));
      expect(find.byTooltip('తరువాతి అక్షరం'), findsOneWidget);
      expect(_canvas(tester).session, same(session));
      expect(session.strokes.length, 1);
      expect(settings.englishHelper, originalHelper);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Telugu practice localizes help, notes and comparison actions', (
    tester,
  ) async {
    await _mount(tester, startPractice: false);
    await _tap(tester, find.byKey(const ValueKey('writing-language-telugu')));
    await _choose(tester, 'mark-visarga');
    expect(find.text('అక్షరం మీద వేలితో రాయండి.'), findsOneWidget);
    expect(
      find.text(
        'సాధన కోసం ః గుర్తును ‘అ’తో చూపిస్తున్నాం; ఇది అదనపు అచ్చు కాదు.',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byTooltip('రాత సాధన గురించి'));
    expect(
      find.textContaining('అక్షరం మీద వేలితో లేదా స్టైలస్‌తో రాయండి.'),
      findsOneWidget,
    );
    expect(find.text('అర్థమైంది'), findsOneWidget);
    await _tap(tester, find.text('అర్థమైంది'));
    await _draw(tester);
    await _tap(tester, find.byKey(const ValueKey('writing-done')));
    expect(find.text('మీ రాతను చూసుకోండి'), findsOneWidget);
    expect(find.text('మరో సమూహం ఎంచుకోండి'), findsOneWidget);
    expect(
      find.text('Take a look together. This practice has no score.'),
      findsNothing,
    );
    await _tap(tester, find.text('ఇంకా రాద్దాం'));
    expect(_canvas(tester).session.strokes.length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'large dark text uses an accessible language menu throughout Writing',
    (tester) async {
      await _mount(tester, scale: 2.5, dark: true, startPractice: false);
      await _tap(tester, find.byKey(const ValueKey('writing-language-menu')));
      await _tap(tester, find.byKey(const ValueKey('writing-language-telugu')));
      expect(find.text('రాయడం మొదలుపెడదాం'), findsOneWidget);
      await _choose(tester, 'vowel-a');
      expect(find.text('అక్షరం చూపు'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('writing-language-menu')));
      await _tap(
        tester,
        find.byKey(const ValueKey('writing-language-english')),
      );
      expect(find.text('Show letter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'language header keeps phone touch targets usable with moderately enlarged text',
    (tester) async {
      await _mount(
        tester,
        scale: 1.25,
        size: const Size(360, 800),
        startPractice: false,
      );
      for (final language in ['telugu', 'english']) {
        final button = find.byKey(ValueKey('writing-language-$language'));
        expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(48));
        await _tap(tester, button);
        expect(tester.takeException(), isNull);
      }
    },
  );

  test(
    'guninthalu preserve whole bases and compose the correct vowel signs',
    () {
      final ka = writingCollectionPath('guninthalu-consonant-ka').last;
      expect(ka.letters.map((letter) => letter.text), [
        'క',
        'కా',
        'కి',
        'కీ',
        'కు',
        'కూ',
        'కృ',
        'కౄ',
        'కె',
        'కే',
        'కై',
        'కొ',
        'కో',
        'కౌ',
        'కం',
        'కః',
      ]);
      final ksha = writingCollectionPath('guninthalu-consonant-ksha').last;
      expect(ksha.letters[3].text, 'క్షీ');
      expect(ksha.letters[3].guide, 'kṣee');
      expect(ka.letters[14].note, contains('not a vowel sign'));
      final all = writingCollections.expand(
        (collection) => collection.allLetters,
      );
      final ids = all.map((letter) => letter.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(ids, containsAll(writingLetters.map((letter) => letter.id)));
    },
  );

  testWidgets('drawing claims the drag instead of scrolling the parent', (
    tester,
  ) async {
    await _mount(tester, size: const Size(320, 568));
    final scroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const ValueKey('writing-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final before = scroll.position.pixels;
    final target = find.byType(WritingCanvas);
    final center = tester.getCenter(target);
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(0, -90));
    await gesture.up();
    await tester.pump();
    expect(_canvas(tester).session.strokes.length, 1);
    expect(scroll.position.pixels, before);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'stylus input ignores a second pointer and cancellation rolls back',
    (tester) async {
      await _mount(tester);
      final center = tester.getCenter(find.byType(WritingCanvas));
      final stylus = await tester.createGesture(
        pointer: 7,
        kind: PointerDeviceKind.stylus,
      );
      final second = await tester.createGesture(pointer: 8);
      await stylus.down(center);
      await stylus.moveBy(const Offset(20, 20));
      await second.down(center + const Offset(80, 80));
      await second.moveBy(const Offset(20, 0));
      await second.up();
      await stylus.up();
      expect(_canvas(tester).session.strokes.length, 1);
      final cancelled = await tester.startGesture(center);
      await cancelled.moveBy(const Offset(-30, 25));
      await cancelled.cancel();
      await tester.pump();
      expect(_canvas(tester).session.strokes.length, 1);
    },
  );

  testWidgets('letter changes keep separate pages and guide toggle keeps ink', (
    tester,
  ) async {
    await _mount(tester);
    await _draw(tester);
    final first = _canvas(tester).session;
    await _tap(tester, find.byKey(const ValueKey('writing-next')));
    expect(_canvas(tester).letter, 'ఆ');
    expect(_canvas(tester).session.hasInk, isFalse);
    await _draw(tester);
    expect(first.strokes.length, 1);
    await _tap(tester, find.byKey(const ValueKey('writing-previous')));
    expect(_canvas(tester).session, same(first));
    await _tap(tester, find.byKey(const ValueKey('writing-reference')));
    expect(_canvas(tester).showReference, isFalse);
    expect(first.strokes.length, 1);
    await _tap(tester, find.byKey(const ValueKey('writing-clear')));
    expect(first.hasInk, isFalse);
    await _tap(tester, find.byKey(const ValueKey('writing-undo')));
    expect(first.hasInk, isTrue);
  });

  testWidgets('swiping browses letters without changing the inline pad', (
    tester,
  ) async {
    await _mount(tester, size: const Size(360, 800), startPractice: false);
    await _tap(tester, find.byKey(const ValueKey('writing-collection-vowels')));
    await _tap(
      tester,
      find.byKey(const ValueKey('writing-collection-vowels-first')),
    );
    final strip = find.byKey(const ValueKey('writing-letter-strip'));
    final first = find.byKey(const ValueKey('writing-vowel-a'));
    final last = find.byKey(const ValueKey('writing-vowel-uu'));
    Finder checkmarkIn(Finder tile) =>
        find.descendant(of: tile, matching: find.byIcon(Icons.check_rounded));
    final paper = find.byType(WritingCanvas);
    final paperElement = tester.element(paper);
    expect(tester.getRect(strip).bottom, lessThan(tester.getRect(paper).top));
    expect(_canvas(tester).letter, 'అ');
    expect(checkmarkIn(first), findsOneWidget);
    expect(
      tester.getSemantics(first),
      isSemantics(
        label: 'అ, a',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(last.hitTestable(), findsNothing);
    await _draw(tester);
    final firstPage = _canvas(tester).session;

    await tester.drag(strip, const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(_canvas(tester).session, same(firstPage));
    expect(firstPage.strokes, hasLength(1));
    expect(last.hitTestable(), findsOneWidget);
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(tester.element(paper), same(paperElement));
    expect(_canvas(tester).letter, 'ఊ');
    expect(_canvas(tester).session.hasInk, isFalse);
    expect(checkmarkIn(first), findsNothing);
    expect(checkmarkIn(last), findsOneWidget);
    expect(
      tester.getSemantics(last),
      isSemantics(label: 'ఊ, oo', isSelected: true),
    );
    await _draw(tester);
    final lastPage = _canvas(tester).session;

    await tester.drag(strip, const Offset(260, 0));
    await tester.pumpAndSettle();
    await tester.tap(first.hitTestable());
    await tester.pumpAndSettle();
    expect(_canvas(tester).session, same(firstPage));
    expect(firstPage.strokes, hasLength(1));
    expect(lastPage.strokes, hasLength(1));
  });

  testWidgets('self-comparison is unscored and Next opens the next letter', (
    tester,
  ) async {
    await _mount(tester);
    expect(
      tester
          .widget<FilledButton>(
            find.descendant(
              of: find.byKey(const ValueKey('writing-done')),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await _draw(tester);
    await _tap(tester, find.byKey(const ValueKey('writing-done')));
    expect(find.text('Look at your writing'), findsOneWidget);
    expect(
      find.text('Take a look together. This practice has no score.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Next letter'));
    expect(_canvas(tester).letter, 'ఆ');
    expect(_canvas(tester).session.hasInk, isFalse);
    await _choose(tester, 'mark-visarga');
    await _draw(tester);
    await _tap(tester, find.byKey(const ValueKey('writing-done')));
    expect(find.text('Next letter'), findsNothing);
    await _tap(tester, find.text('Keep practising'));
    expect(_canvas(tester).letter, 'అః');
    expect(_canvas(tester).session.hasInk, isTrue);
  });

  testWidgets('category choices keep drawings and Next stays inside a set', (
    tester,
  ) async {
    await _mount(tester);
    final previous = find.byKey(const ValueKey('writing-previous'));
    expect(tester.widget<IconButton>(previous).onPressed, isNull);
    await _draw(tester);
    final first = _canvas(tester).session;
    await _choose(tester, 'consonant-rra');
    expect(_canvas(tester).letter, 'ఱ');
    expect(_canvas(tester).session.hasInk, isFalse);
    await _draw(tester);
    await _choose(tester, 'vowel-a');
    expect(_canvas(tester).session, same(first));
    expect(first.strokes.length, 1);
    await _choose(tester, 'vowel-au');
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('writing-next')))
          .onPressed,
      isNull,
    );
    await _tap(tester, previous);
    expect(_canvas(tester).letter, 'ఓ');
    await _choose(tester, 'consonant-ka');
    expect(tester.widget<IconButton>(previous).onPressed, isNull);
    await _choose(tester, 'mark-visarga');
    expect(_canvas(tester).letter, 'అః');
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('writing-next')))
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  for (final config in [
    (size: const Size(320, 568), scale: 1.0, dark: false),
    (size: const Size(390, 844), scale: 1.0, dark: true),
    (size: const Size(844, 390), scale: 1.0, dark: false),
    (size: const Size(1024, 768), scale: 1.0, dark: false),
    (size: const Size(320, 844), scale: 2.5, dark: true),
  ]) {
    testWidgets('writing and comparison fit $config', (tester) async {
      await _mount(
        tester,
        size: config.size,
        scale: config.scale,
        dark: config.dark,
      );
      expect(tester.takeException(), isNull);
      final canvasSize = tester.getSize(find.byType(WritingCanvas));
      expect(canvasSize.width, canvasSize.height);
      expect(canvasSize.width, greaterThanOrEqualTo(236));
      await _draw(tester);
      await _tap(tester, find.byKey(const ValueKey('writing-done')));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Next letter'));
      expect(_canvas(tester).letter, 'ఆ');
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(360, 800),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets('main writing action is fully visible at $size', (
      tester,
    ) async {
      await _mount(
        tester,
        size: size,
        padding: const EdgeInsets.only(top: 48, bottom: 24),
      );
      final action = find.byKey(const ValueKey('writing-done'));
      final bounds = tester.getRect(action);
      expect(bounds.top, greaterThanOrEqualTo(0));
      expect(bounds.bottom, lessThanOrEqualTo(size.height - 24));
      expect(bounds.height, greaterThanOrEqualTo(60));
      expect(action.hitTestable(), findsOneWidget);
      if (size.width >= 760) {
        await _choose(tester, 'guninthalu-consonant-ksha-ii');
        expect(
          tester.getSize(find.byType(WritingCanvas)).width,
          greaterThanOrEqualTo(420),
        );
        expect(action.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'flag off preserves Home; preview never changes saved game data',
    (tester) async {
      final store = MemoryLearningStore();
      final progress = LearningProgress(store, autoSave: false);
      addTearDown(progress.dispose);
      await progress.load();
      progress.saveSession('existing-kids-game', {'step': 2});
      await progress.flush();
      final before = store.value;
      await _mount(
        tester,
        screen: const AppShell(writingEnabled: false),
        progress: progress,
      );
      expect(find.byKey(const ValueKey('home-writing')), findsNothing);
      expect(find.byKey(const ValueKey('nav-writing')), findsNothing);
      expect(
        tester
            .widget<NavigationBar>(find.byType(NavigationBar))
            .destinations
            .length,
        4,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await _mount(
        tester,
        screen: const AppShell(writingEnabled: true),
        progress: progress,
      );
      expect(
        tester.widget(find.byKey(const ValueKey('home-writing'))),
        isA<FeatureCard>(),
      );
      await _tap(tester, find.byKey(const ValueKey('home-writing')));
      expect(find.byType(WritingScreen), findsOneWidget);
      await _choose(tester, 'vowel-a');
      await _draw(tester);
      await _tap(tester, find.byKey(const ValueKey('writing-done')));
      await _tap(tester, find.text('Next letter'));
      final cleanPage = await _paperPixels(tester);
      final interrupted = await tester.startGesture(
        tester.getCenter(find.byType(WritingCanvas)),
      );
      await interrupted.moveBy(const Offset(12, 15));
      await tester.pump();
      expect(await _paperPixels(tester), isNot(orderedEquals(cleanPage)));
      await _tap(tester, find.byKey(const ValueKey('nav-home')));
      await interrupted.up();
      expect(find.byType(WritingScreen), findsNothing);
      expect(find.byKey(const ValueKey('home-resume')), findsOneWidget);
      expect(progress.lastDestination, 'kids');
      await progress.flush();
      expect(store.value, before);
      expect(store.recovery, isNull);
      await _tap(tester, find.byKey(const ValueKey('nav-writing')));
      expect(_canvas(tester).letter, 'ఆ');
      expect(_canvas(tester).session.isDrawing, isFalse);
      expect(_canvas(tester).session.hasInk, isFalse);
      expect(await _paperPixels(tester), orderedEquals(cleanPage));
      await _tap(tester, find.byKey(const ValueKey('writing-previous')));
      expect(_canvas(tester).session.strokes.length, 1);
      await _tap(tester, find.byKey(const ValueKey('nav-progress')));
      expect(
        tester
            .widget<BottomNavigation>(find.byType(BottomNavigation))
            .selectedIndex,
        3,
      );
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        4,
      );
      await progress.flush();
      expect(store.value, before);
      expect(tester.takeException(), isNull);
    },
  );

  for (final config in [
    (size: const Size(360, 800), scale: 1.0),
    (size: const Size(390, 844), scale: 1.0),
    (size: const Size(320, 844), scale: 2.5),
  ]) {
    testWidgets('writing remains usable above bottom navigation at $config', (
      tester,
    ) async {
      await _mount(
        tester,
        screen: const AppShell(writingEnabled: true),
        size: config.size,
        scale: config.scale,
        padding: const EdgeInsets.only(top: 48, bottom: 24),
      );
      await _tap(tester, find.byKey(const ValueKey('nav-writing')));
      expect(tester.takeException(), isNull);
      await _choose(tester, 'vowel-a');
      if (config.scale == 1) {
        expect(
          tester.getSize(find.byType(WritingCanvas)).width,
          greaterThanOrEqualTo(236),
        );
        final action = find.byKey(const ValueKey('writing-done'));
        expect(action.hitTestable(), findsOneWidget);
        expect(
          tester.getRect(action).bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(BottomNavigation)).top),
        );
      }
      await _choose(tester, 'mark-anusvara');
      expect(_canvas(tester).letter, 'అం');
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(360, 800), const Size(390, 844)]) {
    testWidgets('categories and consonant groups need no scrolling at $size', (
      tester,
    ) async {
      await _mount(
        tester,
        screen: const AppShell(writingEnabled: true),
        size: size,
        padding: const EdgeInsets.only(top: 48, bottom: 24),
      );
      await _tap(tester, find.byKey(const ValueKey('nav-writing')));
      final navTop = tester.getRect(find.byType(BottomNavigation)).top;
      for (final collection in writingCollections) {
        final tile = find.byKey(
          ValueKey('writing-collection-${collection.id}'),
        );
        expect(tile.hitTestable(), findsOneWidget);
        expect(tester.getRect(tile).bottom, lessThanOrEqualTo(navTop));
      }
      await _tap(
        tester,
        find.byKey(const ValueKey('writing-collection-consonants')),
      );
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(const ValueKey('writing-letter-picker')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(
        find
            .byKey(const ValueKey('writing-collection-consonants-sha'))
            .hitTestable(),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const ValueKey('writing-all-categories')));
      await _tap(
        tester,
        find.byKey(const ValueKey('writing-collection-guninthalu')),
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(
        find
            .byKey(const ValueKey('writing-collection-guninthalu-sha'))
            .hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tapping a form brings the following forms into view', (
    tester,
  ) async {
    await _mount(tester);
    await _choose(tester, 'guninthalu-consonant-ka-a');
    final koo = find.byKey(
      const ValueKey('writing-guninthalu-consonant-ka-uu'),
    );
    await tester.ensureVisible(koo);
    await tester.pumpAndSettle();
    await _tap(tester, koo);
    expect(_canvas(tester).letter, 'కూ');
    for (final next in ['r', 'rr']) {
      expect(
        find
            .byKey(ValueKey('writing-guninthalu-consonant-ka-$next'))
            .hitTestable(),
        findsOneWidget,
      );
    }
  });

  testWidgets('guninthalu stay together and preserve separate practice ink', (
    tester,
  ) async {
    await _mount(tester);
    await _draw(tester);
    final vowelPage = _canvas(tester).session;
    await _choose(tester, 'guninthalu-consonant-ka-ii');
    expect(_canvas(tester).letter, 'కీ');
    expect(_canvas(tester).session.hasInk, isFalse);
    await _draw(tester);
    final guninthamPage = _canvas(tester).session;
    final paper = tester.element(find.byType(WritingCanvas));
    await _tap(
      tester,
      find.byKey(const ValueKey('writing-base-guninthalu-consonant-kha-a')),
    );
    expect(tester.element(find.byType(WritingCanvas)), same(paper));
    expect(_canvas(tester).letter, 'ఖ');
    expect(_canvas(tester).session.hasInk, isFalse);
    await _tap(
      tester,
      find.byKey(const ValueKey('writing-base-guninthalu-consonant-ka-a')),
    );
    await _tap(
      tester,
      find.byKey(const ValueKey('writing-guninthalu-consonant-ka-ii')),
    );
    expect(_canvas(tester).session, same(guninthamPage));
    await _tap(
      tester,
      find.byKey(const ValueKey('writing-guninthalu-consonant-ka-anusvara')),
    );
    final strip = find.byKey(const ValueKey('writing-letter-strip'));
    final last = find.byKey(
      const ValueKey('writing-guninthalu-consonant-ka-visarga'),
    );
    await tester.drag(strip, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(last.hitTestable(), findsNothing);
    await _draw(tester);
    await _tap(tester, find.byKey(const ValueKey('writing-done')));
    await _tap(tester, find.text('Next letter'));
    expect(_canvas(tester).letter, 'కః');
    expect(last.hitTestable(), findsOneWidget);
    await _draw(tester);
    await _tap(tester, find.byKey(const ValueKey('writing-done')));
    await _tap(tester, find.text('Next letter'));
    expect(_canvas(tester).letter, 'ఖ');
    await _tap(tester, find.byKey(const ValueKey('writing-previous')));
    expect(_canvas(tester).letter, 'కః');
    await _tap(tester, find.byKey(const ValueKey('writing-next')));
    expect(_canvas(tester).letter, 'ఖ');

    final family = writingCollectionPath(
      'guninthalu-consonant-ka',
    ).reversed.elementAt(1);
    final lastBase = family.children.last;
    await _choose(tester, lastBase.letters.last.id);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('writing-next')))
          .onPressed,
      isNull,
    );
    await _draw(tester);
    await _tap(tester, find.byKey(const ValueKey('writing-done')));
    await _tap(tester, find.text('Choose another group'));
    expect(
      find
          .byKey(const ValueKey('writing-collection-guninthalu-pa'))
          .hitTestable(),
      findsOneWidget,
    );
    await _choose(tester, 'guninthalu-consonant-ka-ii');
    expect(_canvas(tester).session, same(guninthamPage));
    await _choose(tester, 'vowel-a');
    expect(_canvas(tester).session, same(vowelPage));
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(360, 800), const Size(390, 844)]) {
    testWidgets('each gunintham strip holds all forms above its pad at $size', (
      tester,
    ) async {
      await _mount(
        tester,
        screen: const AppShell(writingEnabled: true),
        size: size,
        padding: const EdgeInsets.only(top: 48, bottom: 24),
      );
      await _tap(tester, find.byKey(const ValueKey('nav-writing')));
      for (final base in ['ka', 'ksha']) {
        await _choose(tester, 'guninthalu-consonant-$base-ii');
        final strip = find.byKey(const ValueKey('writing-letter-strip'));
        final collection = writingCollectionPath(
          'guninthalu-consonant-$base',
        ).last;
        final paper = find.byType(WritingCanvas);
        final bases = find.byKey(const ValueKey('writing-base-strip'));
        expect(
          tester.getRect(bases).bottom,
          lessThan(tester.getRect(strip).top),
        );
        expect(
          tester.getRect(strip).bottom,
          lessThan(tester.getRect(paper).top),
        );
        expect(tester.getSize(paper).width, greaterThanOrEqualTo(236));
        for (final letter in collection.letters) {
          final tile = find.descendant(
            of: strip,
            matching: find.byKey(ValueKey('writing-${letter.id}')),
          );
          expect(tile, findsOneWidget);
          expect(tester.getSize(tile).shortestSide, greaterThanOrEqualTo(48));
        }
        final scroll = tester.state<ScrollableState>(
          find.descendant(of: strip, matching: find.byType(Scrollable)),
        );
        expect(scroll.position.maxScrollExtent, greaterThan(0));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('guninthalu strip remains reachable with large dark text', (
    tester,
  ) async {
    await _mount(tester, scale: 2.5, dark: true, startPractice: false);
    await _choose(tester, 'guninthalu-consonant-ksha-visarga');
    expect(_canvas(tester).letter, 'క్షః');
    await _choose(tester, 'guninthalu-consonant-ka-a');
    expect(_canvas(tester).letter, 'క');
    expect(tester.takeException(), isNull);
  });

  for (final category in writingCollections) {
    testWidgets('all ${category.english} open and select directly in Writing', (
      tester,
    ) async {
      await _mount(tester, size: const Size(390, 844), startPractice: false);

      Future<void> open(WritingCollection collection) => _tap(
        tester,
        find.byKey(ValueKey('writing-collection-${collection.id}')),
      );

      Future<void> practice(WritingCollection set) async {
        final strip = find.byKey(const ValueKey('writing-letter-strip'));
        for (final letter in set.letters) {
          final tile = find.descendant(
            of: strip,
            matching: find.byKey(ValueKey('writing-${letter.id}')),
          );
          await tester.ensureVisible(tile);
          await tester.pump();
          await tester.tap(tile.hitTestable());
          await tester.pump();
          expect(_canvas(tester).letter, letter.text, reason: letter.id);
        }
      }

      await open(category);
      if (category.children.isEmpty) {
        await practice(category);
      } else {
        for (final group in category.children) {
          await open(group);
          expect(find.byType(WritingCanvas), findsOneWidget, reason: group.id);
          if (group.children.isEmpty) {
            await practice(group);
          } else {
            final bases = find.byKey(const ValueKey('writing-base-strip'));
            for (final base in group.children) {
              await _tap(
                tester,
                find.descendant(
                  of: bases,
                  matching: find.byKey(
                    ValueKey('writing-base-${base.letters.first.id}'),
                  ),
                ),
              );
              await practice(base);
            }
          }
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byType(WritingCanvas), findsNothing);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Android Back walks up the writing hierarchy before Home', (
    tester,
  ) async {
    await _mount(tester, screen: const AppShell(writingEnabled: true));
    await _tap(tester, find.byKey(const ValueKey('nav-writing')));
    await _choose(tester, 'vowel-a');
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await back();
    expect(find.byType(WritingCanvas), findsNothing);
    expect(
      find.byKey(const ValueKey('writing-collection-vowels-next')),
      findsOneWidget,
    );
    await back();
    expect(
      find.byKey(const ValueKey('writing-collection-guninthalu')),
      findsOneWidget,
    );
    await back();
    expect(
      tester
          .widget<BottomNavigation>(find.byType(BottomNavigation))
          .selectedIndex,
      0,
    );
    await _tap(tester, find.byKey(const ValueKey('nav-progress')));
    await back();
    expect(
      tester
          .widget<BottomNavigation>(find.byType(BottomNavigation))
          .selectedIndex,
      0,
    );
    expect(tester.takeException(), isNull);
  });
}
