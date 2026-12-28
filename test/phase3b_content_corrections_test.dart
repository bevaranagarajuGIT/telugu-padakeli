import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/core/kids_learning_controller.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/data/content_wording_revisions.dart';
import 'package:telugu_padakeli/features/writing/writing_letters.dart';
import 'package:telugu_padakeli/models/kids_learning.dart';
import 'package:telugu_padakeli/models/puzzle.dart';
import 'package:telugu_padakeli/models/riddle.dart';
import 'package:telugu_padakeli/models/telugu_akshara.dart';
import 'package:telugu_padakeli/screens/kids_game_screen.dart';
import 'package:telugu_padakeli/screens/padakeli_screen.dart';
import 'package:telugu_padakeli/screens/riddles_screen.dart';
import 'package:telugu_padakeli/screens/settings_screen.dart';
import 'package:telugu_padakeli/services/engagement_audio_manager.dart';
import 'package:telugu_padakeli/services/kids_learning_service.dart';
import 'package:telugu_padakeli/services/kids_question_service.dart';
import 'package:telugu_padakeli/services/learning_store.dart';
import 'package:telugu_padakeli/services/local_puzzle_repository.dart';
import 'package:telugu_padakeli/services/puzzle_repository.dart';
import 'package:telugu_padakeli/services/riddle_repository.dart';
import 'package:telugu_padakeli/widgets/crossword_grid.dart';

class _Backend implements EngagementAudioBackend {
  _Backend(this.hasApprovedAssets);
  @override
  final bool hasApprovedAssets;
  @override
  Future<void> play(EngagementCue cue) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

class _Puzzles implements PuzzleRepository {
  const _Puzzles(this.puzzles);
  final List<Puzzle> puzzles;
  @override
  Future<List<Puzzle>> getPuzzles() async => puzzles;
  @override
  Future<Puzzle> getBeginnerPuzzle() async => puzzles.first;
}

// Signatures exactly as the app version before the wording corrections saved
// them. They mirror the earlier signature formulas field for field.
const _oldFootprintsQuestion =
    'నడిచే వ్యక్తిని కాదు; అయినా ఎవరో నడిచిన దారిని చూపిస్తాను. '
    'ఇసుకలో వరుసగా కనిపిస్తాను; అల వస్తే చెరిగిపోతాను. నేనెవరు?';
String _oldRiddleSignature(Riddle riddle) {
  final earlier = riddleWordingRevisions[riddle.id];
  return contentSignature([
    riddle.id,
    earlier?.question ?? riddle.question,
    riddle.answer,
    riddle.choices,
    earlier?.hint ?? riddle.hint,
    riddle.explanation,
  ]);
}

String _oldKidsSignature(KidsLearningQuestion question, {String? answer}) {
  final earlier = kidsQuestionWordingRevisions[question.id];
  return jsonEncode([
    question.id,
    earlier?.prompt ?? question.prompt,
    question.englishPrompt,
    answer ?? question.answer,
    question.explanation,
    earlier?.englishExplanation ?? question.englishExplanation,
    question.display,
    question.completedWord,
    question.imageAsset,
    question.tiles,
    question.choices.map((choice) => [choice.telugu, choice.english]).toList(),
  ]);
}

String _oldPuzzleSignature(Puzzle puzzle) {
  final earlier = puzzleClueWordingRevisions[puzzle.id] ?? const {};
  return jsonEncode([
    puzzle.id,
    puzzle.level,
    puzzle.rows,
    for (final (direction, clues) in [
      ('across', puzzle.acrossClues),
      ('down', puzzle.downClues),
    ])
      clues.map((clue) {
        final wording = earlier['$direction:${clue.number}'];
        return [
          clue.number,
          clue.row,
          clue.column,
          clue.answer,
          wording?.clue ?? clue.clue,
          wording?.hint ?? clue.hint,
        ];
      }).toList(),
  ]);
}

String _practiceSignature(Map<String, String> earlierHints) =>
    contentSignature([
      for (final level in const KidsQuestionService().getLevels())
        [
          level.name,
          for (final question in level.questions)
            [
              question.prompt,
              question.answer,
              question.options,
              earlierHints[question.prompt] ?? question.hint,
              question.englishHint,
            ],
        ],
    ]);

Future<void> _mountWithProgress(
  WidgetTester tester,
  LearningProgress progress,
  Widget screen,
) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: progress),
        ChangeNotifierProvider(
          create: (_) => AppSettingsController(progress: progress),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(1),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.runAsync(() => tester.pumpAndSettle());
  await tester.pumpAndSettle();
}

/// Answers whose clue or hint was corrected in Phase 3B; answers, grids and
/// ids must stay exactly as they were.
const _correctedClues = {
  'classic:5:down:1': 'తాళం',
  'classic:7:down:2': 'కవిత',
  'classic:10:down:3': 'పసుపు',
  'classic:15:down:1': 'కవి',
  'classic:17:down:7': 'అతిథి',
  'classic:23:across:1': 'కూర',
  'classic:33:down:1': 'అడుగు',
  'classic:35:across:1': 'తేనె',
  'classic:35:across:3': 'మలి',
  'classic:41:across:5': 'నిమ్మ',
  'classic:42:across:3': 'చిరు',
  'classic:44:across:1': 'వాసన',
  'classic:44:down:1': 'వారం',
  'classic:48:down:1': 'తుది',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('crossword corrections', () {
    test('all 50 grids and 275 answers load and validate unchanged', () async {
      final puzzles = await const LocalPuzzleRepository().getPuzzles();
      expect(puzzles.map((p) => p.id), [for (var i = 1; i <= 50; i++) i]);
      final clues = {
        for (final puzzle in puzzles)
          for (final (direction, list) in [
            ('across', puzzle.acrossClues),
            ('down', puzzle.downClues),
          ])
            for (final clue in list)
              'classic:${puzzle.id}:$direction:${clue.number}': clue,
      };
      expect(clues, hasLength(275));
      for (final MapEntry(:key, :value) in _correctedClues.entries) {
        expect(clues[key]!.answer, value, reason: key);
      }
    });

    test('no clue or hint contains its whole answer', () async {
      final puzzles = await const LocalPuzzleRepository().getPuzzles();
      for (final puzzle in puzzles) {
        for (final clue in [...puzzle.acrossClues, ...puzzle.downClues]) {
          for (final text in [clue.clue, clue.hint ?? '']) {
            expect(
              text.contains(clue.answer),
              isFalse,
              reason: 'Puzzle ${puzzle.id} ${clue.answer}: $text',
            );
          }
        }
      }
    });

    test('guest hint describes the guest, not the host', () async {
      final puzzle = (await const LocalPuzzleRepository().getPuzzles())
          .firstWhere((p) => p.id == 17);
      final guest = puzzle.downClues.firstWhere((c) => c.number == 7);
      expect(guest.hint, 'మనం మర్యాదగా ఆహ్వానించి గౌరవించే వ్యక్తి');
    });
  });

  group('riddle corrections', () {
    test('100 riddles keep one listed answer among unique choices', () async {
      final riddles = await const LocalRiddleRepository().load();
      expect(riddles, hasLength(100));
      expect(riddles.map((r) => r.id).toSet(), hasLength(100));
      for (final riddle in riddles) {
        expect(riddle.choices.where((c) => c == riddle.answer), hasLength(1));
        expect(riddle.choices.toSet(), hasLength(riddle.choices.length));
      }
    });

    test('hints do not reveal or compute the answer', () async {
      final riddles = await const LocalRiddleRepository().load();
      for (final riddle in riddles) {
        expect(
          riddle.hint.contains(riddle.answer),
          isFalse,
          reason: '${riddle.id}: ${riddle.hint}',
        );
      }
      final byId = {for (final riddle in riddles) riddle.id: riddle};
      expect(
        byId['draft-reasoning-sequence']!.hint,
        isNot(contains('ఎనిమిది')),
      );
    });

    test('person and number agree with the intended answers', () async {
      final byId = {
        for (final riddle in await const LocalRiddleRepository().load())
          riddle.id: riddle,
      };
      final footprints = byId['draft-footprints']!;
      expect(footprints.answer, 'అడుగుజాడలు');
      expect(footprints.question, endsWith('మేమెవరం?'));
      expect(footprints.question, isNot(contains('నేనెవరు')));
      expect(
        byId['draft-school-globe']!.question,
        endsWith('చూపిస్తాను. నేనెవరు?'),
      );
      expect(byId['draft-language-script']!.question, endsWith('నేనేమిటి?'));
      expect(
        byId['draft-kitchen-rollingpin']!.question,
        startsWith('పిండి ముద్దపై నన్ను'),
      );
      expect(
        byId['draft-horizons-compost']!.question,
        isNot(contains('అనుకూల')),
      );
      for (final id in [
        'draft-footprints',
        'draft-school-globe',
        'draft-kitchen-rollingpin',
        'draft-language-script',
        'draft-horizons-compost',
        'draft-wildlife-frog',
        'draft-reasoning-sequence',
      ]) {
        expect(byId[id]!.choices, contains(byId[id]!.answer), reason: id);
      }
    });

    test('a riddle solved before its wording was corrected stays solved; '
        'a record for a different answer does not', () async {
      final riddles = await const LocalRiddleRepository().load();
      final edited = riddles.firstWhere((r) => r.id == 'draft-footprints');
      final unchanged = riddles.firstWhere(
        (r) => !riddleWordingRevisions.containsKey(r.id),
      );
      // Exactly what the previous app version saved for this riddle.
      final oldSignature = contentSignature([
        edited.id,
        _oldFootprintsQuestion,
        edited.answer,
        edited.choices,
        edited.hint,
        edited.explanation,
      ]);
      expect(oldSignature, isNot(edited.signature));
      final otherAnswer = contentSignature([
        edited.id,
        riddleWordingRevisions[edited.id]!.question,
        edited.choices.firstWhere((choice) => choice != edited.answer),
        edited.choices,
        edited.hint,
        edited.explanation,
      ]);
      final progress = RiddleProgress(riddles, {
        edited.id: {'signature': oldSignature, 'solved': true},
        unchanged.id: {'signature': unchanged.signature, 'solved': true},
      });
      expect(progress.isSolved(edited), isTrue);
      expect(progress.isSolved(unchanged), isTrue);
      expect(progress.solvedCount, 2);
      expect(edited.acceptsSignature(otherAnswer), isFalse);
      expect(edited.acceptsSignature(unchanged.signature), isFalse);
      for (final riddle in riddles) {
        expect(
          riddle.acceptsSignature(_oldRiddleSignature(riddle)),
          isTrue,
          reason: riddle.id,
        );
      }
    });
  });

  group('Kids and practice corrections', () {
    final activities = const KidsLearningService().getActivities();
    final questions = {
      for (final activity in activities)
        for (final question in activity.questions)
          '${activity.id}:${question.id}': question,
    };

    test('builder prompts never contain the word to be built', () {
      for (final activity in activities.where(
        (a) => a.type == KidsActivityType.builder,
      )) {
        for (final question in activity.questions) {
          expect(
            question.prompt.contains(question.answer),
            isFalse,
            reason: '${question.id}: ${question.prompt}',
          );
        }
      }
      expect(questions['builder-3:build-3-jackal']!.answer, 'నక్క');
    });

    test('synonym explanations name both distinct Telugu words', () {
      for (final question in questions.values) {
        final match = RegExp(
          r'^(.+) and (.+) have similar meanings\.$',
        ).firstMatch(question.englishExplanation);
        if (match != null) {
          expect(
            match.group(1)!.toLowerCase(),
            isNot(match.group(2)!.toLowerCase()),
            reason: question.id,
          );
        }
      }
      expect(
        questions['meanings-2:meaning-water']!.englishExplanation,
        'నీరు and జలం both mean water.',
      );
      expect(
        questions['meanings-2:meaning-earth']!.englishExplanation,
        'భూమి and పృథ్వి both mean the Earth.',
      );
      expect(
        questions['meanings-2:meaning-friend']!.englishExplanation,
        'మిత్రుడు and స్నేహితుడు both mean friend.',
      );
      expect(
        questions['meanings-2:meaning-forest']!.englishExplanation,
        'Woodland and forest have similar meanings.',
      );
    });

    test('corrected situation prompts keep their answers', () {
      final school = questions['situations-school:situations-school-5']!;
      expect(school.prompt, startsWith('గ్రంథాలయం నుంచి తెచ్చిన పుస్తకాన్ని'));
      expect(school.answer, 'గడువులో తిరిగి ఇవ్వాలి');
      final screen = questions['digital-choices:digital-choices-5']!;
      expect(screen.prompt, startsWith('చాలాసేపటి నుంచి'));
      expect(screen.prompt, isNot(contains('దీర్ఘకాలం')));
    });

    test('practice hints never contain the completed word or the four '
        'corrected missing aksharas', () {
      final levels = const KidsQuestionService().getLevels();
      final all = [for (final l in levels) ...l.questions];
      for (final question in all) {
        final word = question.prompt.replaceFirst('_', question.answer);
        expect(question.hint.contains(word), isFalse, reason: question.prompt);
      }
      for (final prompt in ['వి_నం', 'పరి_భ్రత', 'సమా_త్వం', 'సాంకే_కం']) {
        final question = all.firstWhere((q) => q.prompt == prompt);
        expect(
          question.hint
              .split(RegExp(r'[\s,.;:]+'))
              .where((word) => word.isNotEmpty)
              .expand(TeluguAkshara.split)
              .contains(question.answer),
          isFalse,
          reason: '$prompt: ${question.hint}',
        );
      }
    });

    testWidgets('practice screen uses the clearer missing-letter instruction', (
      tester,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppSettingsController(),
          child: const MaterialApp(home: KidsGameScreen()),
        ),
      );
      await tester.pump();
      expect(
        find.textContaining(
          'ఖాళీలో సరిపోయే అక్షరాన్ని ఎంచుకోండి',
          findRichText: true,
        ),
        findsWidgets,
      );
      expect(
        find.textContaining('తప్పిన అక్షరాన్ని', findRichText: true),
        findsNothing,
      );
    });
  });

  test('writing notes mark the letter name instead of "అతో"', () {
    final notes = [
      for (final letter in writingLetters)
        if (letter.teluguNote != null) letter.teluguNote!,
    ];
    expect(notes.where((n) => n.contains('‘అ’తో')), hasLength(2));
    expect(notes.where((n) => n.contains(' అతో ')), isEmpty);
  });

  group('Settings language', () {
    for (final scale in [1.0, 1.25, 1.5, 2.0]) {
      for (final available in [true, false]) {
        testWidgets('renders at ${(scale * 100).round()}% text '
            '(sounds ${available ? 'available' : 'unavailable'})', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final settings = AppSettingsController();
          final audio = EngagementAudioManager(
            settings,
            backend: _Backend(available),
          );
          addTearDown(() {
            audio.dispose();
            settings.dispose();
          });
          settings.setSoundEnabled(true);
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: settings),
                Provider.value(value: audio),
              ],
              child: MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: const SettingsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final toggle = find.byKey(const ValueKey('sound-setting'));
          await tester.ensureVisible(toggle);
          await tester.pumpAndSettle();
          expect(find.textContaining('ఆటలో శబ్దాలు'), findsOneWidget);
          expect(
            find.textContaining('Reward sound preference'),
            findsOneWidget,
          );
          final subtitle =
              (tester.widget<SwitchListTile>(toggle).subtitle! as Text).data!;
          if (available) {
            expect(subtitle, contains('సరైన సమాధానం'));
            for (final (cue, label) in [
              (EngagementCue.correct, 'సరైన సమాధానం / Correct'),
              (EngagementCue.retry, 'మళ్లీ ప్రయత్నించండి / Retry'),
              (EngagementCue.completion, 'పూర్తయింది / Complete'),
              (EngagementCue.reward, 'బహుమతి / Reward'),
            ]) {
              final button = find.byKey(ValueKey('sound-preview-${cue.name}'));
              await tester.ensureVisible(button);
              await tester.pumpAndSettle();
              expect(
                find.descendant(of: button, matching: find.text(label)),
                findsOneWidget,
              );
              expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
            }
          } else {
            expect(subtitle, startsWith('ప్రస్తుతం శబ్దాలు లేవు.'));
            expect(subtitle, isNot(contains('అనుమతి')));
            expect(
              find.byKey(const ValueKey('sound-preview-correct')),
              findsNothing,
            );
          }
          final status = find.byKey(const ValueKey('pronunciation-status'));
          await tester.ensureVisible(status);
          await tester.pumpAndSettle();
          final text = tester.widget<Text>(status).data!;
          expect(
            text,
            startsWith('తెలుగు ఉచ్చారణ ఆడియో ఇంకా అందుబాటులో లేదు.'),
          );
          expect(text, contains('not available yet'));
          expect(text, isNot(contains('bundled')));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('saved progress survives wording corrections', () {
    late List<Riddle> riddles;
    late List<Puzzle> puzzles;
    setUpAll(() async {
      riddles = await const LocalRiddleRepository().load();
      puzzles = await const LocalPuzzleRepository().getPuzzles();
    });

    testWidgets('riddles solved before the corrections reopen solved, with '
        'every level still complete', (tester) async {
      final saved = LearningProgress(MemoryLearningStore(), autoSave: false);
      addTearDown(saved.dispose);
      final answers = {
        for (final riddle in riddles)
          riddle.id: {'signature': _oldRiddleSignature(riddle), 'solved': true},
      };
      final footprints = riddles.firstWhere((r) => r.id == 'draft-footprints');
      answers[footprints.id] = {
        'signature': contentSignature([
          footprints.id,
          _oldFootprintsQuestion,
          footprints.answer,
          footprints.choices,
          footprints.hint,
          footprints.explanation,
        ]),
        'solved': true,
      };
      saved.saveRiddles({'current': riddles.last.id, 'answers': answers});
      final before = RiddleProgress(
        riddles,
        savedMap(saved.riddles['answers']),
      );
      expect(
        riddles
            .where((r) => _oldRiddleSignature(r) != r.signature)
            .map((r) => r.id)
            .toSet(),
        riddleWordingRevisions.keys.toSet(),
      );
      expect(before.solvedCount, riddles.length);
      expect(before.completedLevelCount, before.levels.length);
      await _mountWithProgress(
        tester,
        saved,
        const RiddlesScreen(resume: true),
      );
      expect(
        find.byKey(const ValueKey('riddle-completion-motion')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('riddle-choice-${riddles.last.answer}')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    test('Kids activities completed before the corrections stay completed '
        'and adopt the current signatures', () {
      final activities = const KidsLearningService().getActivities();
      final edited = activities
          .where(
            (activity) => activity.questions.any(
              (q) => kidsQuestionWordingRevisions.containsKey(q.id),
            ),
          )
          .toList();
      expect(edited.map((a) => a.id).toSet(), {
        'builder-3',
        'meanings-2',
        'situations-school',
        'digital-choices',
        // Phase 3C English capitalisation (OD-15).
        'meanings',
        'meanings-3',
      });
      for (final activity in edited) {
        final last = activity.questions.last;
        final saved = <String, dynamic>{
          'questionId': last.id,
          'signature': _oldKidsSignature(last),
          'solved': {
            for (final q in activity.questions) q.id: _oldKidsSignature(q),
          },
          'choice': null,
          'tiles': <int>[],
          'answerState': 'correct',
          'complete': true,
          'answerOrderSeed': 7,
        };
        expect(
          KidsActivitySession.hasSavedCompletion(activity, saved),
          isTrue,
          reason: activity.id,
        );
        final storage = LearningProgress(
          MemoryLearningStore(),
          autoSave: false,
        );
        addTearDown(storage.dispose);
        storage.saveSession(activity.id, saved);
        final session = KidsActivitySession(activity, () {}, storage: storage);
        addTearDown(session.dispose);
        expect(session.complete, isTrue, reason: activity.id);
        expect(session.score, activity.questions.length);
        expect(session.snapshot()['solved'], {
          for (final q in activity.questions) q.id: q.progressSignature,
        });

        final changed = activity.questions.firstWhere(
          (q) => kidsQuestionWordingRevisions.containsKey(q.id),
        );
        final otherAnswer = {
          ...saved['solved'] as Map<String, String>,
          changed.id: _oldKidsSignature(changed, answer: '${changed.answer}x'),
        };
        expect(
          KidsActivitySession.hasSavedCompletion(activity, {
            ...saved,
            'solved': otherAnswer,
          }),
          isFalse,
          reason: activity.id,
        );
      }
      final jackal = edited
          .firstWhere((a) => a.id == 'builder-3')
          .questions
          .firstWhere((q) => q.id == 'build-3-jackal');
      expect(_oldKidsSignature(jackal), contains('అడవిలో ఉండే నక్క పేరు'));
    });

    testWidgets('an unfinished crossword saved under the earlier clue wording '
        'keeps its letters and hints', (tester) async {
      final saved = LearningProgress(MemoryLearningStore(), autoSave: false);
      addTearDown(saved.dispose);
      final puzzle = puzzles.firstWhere((p) => p.id == 5);
      final oldSignature = _oldPuzzleSignature(puzzle);
      expect(oldSignature, contains('తాళం చెవితో తెరిచేది'));
      expect(oldSignature, isNot(puzzle.progressSignature));
      final clue = puzzle.acrossClues.first;
      final selected = clue.row * puzzle.gridSize + clue.column;
      saved.saveBoard('classic', {
        'id': puzzle.id,
        'signature': oldSignature,
        'cells': [
          for (var i = 0; i < puzzle.gridSize * puzzle.gridSize; i++)
            i == selected
                ? puzzle.answerAt(i ~/ puzzle.gridSize, i % puzzle.gridSize)
                : '',
        ],
        'direction': 'across',
        'clue': clue.number,
        'cell': selected,
        'hints': 2,
        'complete': false,
      });
      await _mountWithProgress(
        tester,
        saved,
        PadakeliScreen(repository: _Puzzles(puzzles)),
      );
      expect(find.textContaining('Saved content changed'), findsNothing);
      final grid = tester.widget<CrosswordGrid>(find.byType(CrosswordGrid));
      expect(grid.puzzle.id, puzzle.id);
      expect(
        grid.controllers[clue.row][clue.column].text,
        puzzle.answerAt(clue.row, clue.column),
      );
      expect(saved.board('classic')['hints'], 2);
      expect(saved.completedPuzzles, isEmpty);
      for (final item in puzzles) {
        expect(
          item.acceptsProgressSignature(_oldPuzzleSignature(item)),
          isTrue,
          reason: '${item.id}',
        );
        if (!puzzleClueWordingRevisions.containsKey(item.id)) {
          expect(_oldPuzzleSignature(item), item.progressSignature);
        }
      }
      expect(
        puzzle.acceptsProgressSignature(
          _oldPuzzleSignature(puzzles.firstWhere((p) => p.id == 6)),
        ),
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    for (final earlier in [true, false]) {
      testWidgets(
        'a practice session saved under '
        '${earlier ? 'the earlier hints keeps its place' : 'unknown content starts fresh'}',
        (tester) async {
          final storage = LearningProgress(
            MemoryLearningStore(),
            autoSave: false,
          );
          addTearDown(storage.dispose);
          final levels = const KidsQuestionService().getLevels();
          final level = levels.firstWhere(
            (l) => l.questions.any((q) => q.prompt == 'వి_నం'),
          );
          expect(
            _practiceSignature(practiceHintRevisions),
            isNot(_practiceSignature(const {})),
          );
          storage.savePractice({
            'signature': earlier
                ? _practiceSignature(practiceHintRevisions)
                : _practiceSignature(const {'వి_నం': 'వేరే సూచన'}),
            'level': level.name,
            'question': 'వి_నం',
            'score': 3,
            'choice': null,
            'scored': false,
            'complete': false,
            'levelComplete': false,
            'answerOrderSeed': 5,
          });
          await _mountWithProgress(tester, storage, const KidsGameScreen());
          expect(
            find.textContaining('Practice content changed'),
            earlier ? findsNothing : findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('kids-answer-క్షా')),
            earlier ? findsOneWidget : findsNothing,
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  });
}
