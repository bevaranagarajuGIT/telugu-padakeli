// Release QA supplemental coverage, first run outside the repository as
// release_qa_isolated_test.dart (QA-001..QA-033). Assets are read through the
// bundle so the tests do not depend on the working directory.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telugu_padakeli/main.dart';
import 'package:telugu_padakeli/models/puzzle.dart';
import 'package:telugu_padakeli/models/riddle.dart';
import 'package:telugu_padakeli/models/telugu_akshara.dart';
import 'package:telugu_padakeli/services/onboarding_store.dart';
import 'package:telugu_padakeli/shared/widgets/opening_artwork.dart';
import 'package:telugu_padakeli/widgets/premium_telugu_text.dart';

class _ReturningUser implements OnboardingStore {
  const _ReturningUser();
  @override
  Future<bool> hasCompleted() => SynchronousFuture(true);
  @override
  Future<void> complete() async {}
}

Future<Object?> _pack(String file) async =>
    jsonDecode(await rootBundle.loadString('assets/data/$file.json'));

List<String> _duplicates(Iterable<String> values) {
  final counts = <String, int>{};
  for (final value in values) {
    counts.update(value, (n) => n + 1, ifAbsent: () => 1);
  }
  return [
    for (final entry in counts.entries)
      if (entry.value > 1) entry.key,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  test(
    'QA authored inventory: all packs, unique exact choices and puzzle connectivity',
    () async {
      final puzzles = ((await _pack('sample_puzzles')) as List)
          .cast<Map<String, dynamic>>()
          .map(Puzzle.fromJson)
          .toList();
      final rawRiddles = (await _pack('riddles')) as Map<String, dynamic>;
      final riddles = (rawRiddles['riddles'] as List)
          .cast<Map<String, dynamic>>()
          .map(Riddle.fromJson)
          .toList();
      final inventory = (await _pack('content_review')) as Map<String, dynamic>;
      final entries = (inventory['items'] as List).cast<Map<String, dynamic>>();
      final pronunciation =
          (await _pack('pronunciation_pack')) as Map<String, dynamic>;
      final clips = (pronunciation['clips'] as List)
          .cast<Map<String, dynamic>>();

      final localDuplicates = <String>[];
      for (final puzzle in puzzles) {
        puzzle.validate();
        final clues = [...puzzle.acrossClues, ...puzzle.downClues];
        final duplicate = [
          ..._duplicates(clues.map((c) => TeluguAkshara.normalize(c.answer))),
          ..._duplicates(clues.map((c) => c.clue.trim())),
        ];
        if (duplicate.isNotEmpty) {
          localDuplicates.add('${puzzle.id}: $duplicate');
        }
      }

      expect(puzzles.map((p) => p.id).toSet(), hasLength(puzzles.length));
      expect(localDuplicates, isEmpty);
      expect(riddles.map((r) => r.id).toSet(), hasLength(riddles.length));
      expect(_duplicates(riddles.map((r) => r.question.trim())), isEmpty);
      for (final riddle in riddles) {
        final choices = riddle.choices.map(TeluguAkshara.normalize).toList();
        expect(choices.toSet(), hasLength(choices.length), reason: riddle.id);
        expect(
          choices.where((c) => c == TeluguAkshara.normalize(riddle.answer)),
          hasLength(1),
          reason: riddle.id,
        );
        expect(riddle.hint.trim(), isNotEmpty, reason: riddle.id);
        expect(riddle.explanation.trim(), isNotEmpty, reason: riddle.id);
      }
      expect(entries.map((e) => e['id']).toSet(), hasLength(entries.length));
      expect(clips.map((e) => e['id']).toSet(), hasLength(clips.length));
      for (final clip in clips.where(
        (c) => c['status'] != 'pending-recording',
      )) {
        final asset = clip['asset'] as String;
        await expectLater(
          rootBundle.load(asset),
          completes,
          reason: '${clip['id']} $asset',
        );
      }
    },
  );

  for (final (width, height) in [
    (320, 568),
    (360, 640),
    (360, 800),
    (390, 844),
    (412, 915),
    (430, 932),
    (600, 960),
    (800, 1280),
  ]) {
    for (final scale in [1.0, 1.25, 1.5, 2.0]) {
      testWidgets('QA Home and Settings ${width}x$height scale=$scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width.toDouble(), height.toDouble());
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
        await tester.runAsync(
          () => Future.wait([
            rootBundle.loadString('assets/data/sample_puzzles.json'),
            rootBundle.loadString('assets/data/riddles.json'),
          ]),
        );
        await tester.pumpWidget(
          TeluguPadakeliApp(
            onboardingStore: const _ReturningUser(),
            waitForFirstFrame: () => SynchronousFuture<void>(null),
          ),
        );
        await tester.runAsync(
          () => precacheImage(
            ResizeImage.resizeIfNeeded(
              960,
              null,
              const AssetImage(openingTempleAsset),
            ),
            tester.element(find.byType(TeluguPadakeliApp)),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Home layout');
        final settings = find.byTooltip('Settings');
        expect(settings.hitTestable(), findsOneWidget);
        final nav = find.byKey(const ValueKey('nav-progress'));
        expect(nav.hitTestable(), findsOneWidget);
        await tester.tap(settings);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Settings layout');
        final helper = find.byKey(const ValueKey('english-helper-setting'));
        await tester.ensureVisible(helper);
        expect(helper.hitTestable(), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        final culture = find.byKey(const ValueKey('home-culture'));
        await tester.scrollUntilVisible(
          culture,
          180,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 10,
        );
        await tester.pumpAndSettle();
        expect(culture.hitTestable(), findsOneWidget);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Home layout after scrolling',
        );
      });
    }
  }
}
