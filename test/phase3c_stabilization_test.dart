import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:telugu_padakeli/core/app_settings_controller.dart';
import 'package:telugu_padakeli/core/app_theme.dart';
import 'package:telugu_padakeli/core/kids_learning_controller.dart';
import 'package:telugu_padakeli/core/learning_progress.dart';
import 'package:telugu_padakeli/data/content_wording_revisions.dart';
import 'package:telugu_padakeli/models/kids_learning.dart';
import 'package:telugu_padakeli/models/puzzle.dart';
import 'package:telugu_padakeli/models/riddle.dart';
import 'package:telugu_padakeli/screens/kids_game_screen.dart';
import 'package:telugu_padakeli/screens/padakeli_screen.dart';
import 'package:telugu_padakeli/screens/settings_screen.dart';
import 'package:telugu_padakeli/services/kids_learning_service.dart';
import 'package:telugu_padakeli/services/kids_question_service.dart';
import 'package:telugu_padakeli/services/learning_store.dart';
import 'package:telugu_padakeli/services/local_puzzle_repository.dart';
import 'package:telugu_padakeli/services/puzzle_repository.dart';
import 'package:telugu_padakeli/services/riddle_repository.dart';
import 'package:telugu_padakeli/widgets/crossword_grid.dart';

class _Puzzles implements PuzzleRepository {
  const _Puzzles(this.puzzles);
  final List<Puzzle> puzzles;
  @override
  Future<List<Puzzle>> getPuzzles() async => puzzles;
  @override
  Future<Puzzle> getBeginnerPuzzle() async => puzzles.first;
}

class _BrokenPuzzles implements PuzzleRepository {
  const _BrokenPuzzles();
  @override
  Future<List<Puzzle>> getPuzzles() async =>
      throw const FormatException('unreadable');
  @override
  Future<Puzzle> getBeginnerPuzzle() async =>
      throw const FormatException('unreadable');
}

class _ReadOnlyStore implements LearningStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String value) async =>
      throw const LearningStorageException('disk full');
  @override
  Future<void> preserveRecoveryCopy(String value) async {}
}

// Wording used before Phase 3C, written out literally so these tests do not
// depend on the register they verify.
const _earlierCompletionPrompt = 'తప్పిన అక్షరాన్ని ఎంచుకోండి';
const _currentCompletionPrompt = 'ఖాళీలో సరిపోయే అక్షరాన్ని ఎంచుకోండి';
const _earlierExplanations = {
  'meaning-truth': 'truth and truthfulness have similar meanings.',
  'meaning-anger': 'anger and rage have similar meanings.',
  'meaning-forest': 'woodland and forest have similar meanings.',
  'meaning-big': 'big is the opposite of small.',
  'meaning-cold': 'cold is the opposite of heat.',
  'meaning-night': 'night is the opposite of day.',
  'meaning-bad': 'bad is the opposite of good.',
  'meaning-old': 'old is the opposite of new.',
  'meaning-far': 'far is the opposite of near.',
  'meaning-below': 'below is the opposite of above.',
  'meaning-outside': 'outside is the opposite of inside.',
  'meaning-defeat': 'defeat is the opposite of victory.',
  'meaning-less': 'less is the opposite of more.',
  'meaning-end': 'end is the opposite of beginning.',
};
// Phase 3B corrections, already verified against signatures written by the
// pre-Phase-3B app.
const _phase3bKidsIds = {
  'build-3-jackal',
  'meaning-water',
  'meaning-earth',
  'meaning-friend',
  'situations-school-5',
  'digital-choices-5',
};

enum _Save { prePhase3b, phase3b, current }

String _kidsSignature(
  KidsLearningQuestion q, {
  String? prompt,
  String? englishExplanation,
  String? answer,
}) => jsonEncode([
  q.id,
  prompt ?? q.prompt,
  q.englishPrompt,
  answer ?? q.answer,
  q.explanation,
  englishExplanation ?? q.englishExplanation,
  q.display,
  q.completedWord,
  q.imageAsset,
  q.tiles,
  q.choices.map((choice) => [choice.telugu, choice.english]).toList(),
]);

String _earlierPrompt(String prompt) =>
    prompt.replaceFirst(_currentCompletionPrompt, _earlierCompletionPrompt);

String _kidsSaved(KidsLearningQuestion q, _Save save) {
  if (save == _Save.current) return q.progressSignature;
  final phase3b = kidsQuestionWordingRevisions[q.id];
  final pre = save == _Save.prePhase3b && _phase3bKidsIds.contains(q.id);
  return _kidsSignature(
    q,
    prompt: pre && phase3b?.prompt != null
        ? phase3b!.prompt
        : _earlierPrompt(q.prompt),
    englishExplanation: pre && phase3b?.englishExplanation != null
        ? phase3b!.englishExplanation
        : _earlierExplanations[q.id],
  );
}

String _riddleSaved(Riddle r, _Save save) {
  final earlier = save == _Save.prePhase3b
      ? riddleWordingRevisions[r.id]
      : null;
  return contentSignature([
    r.id,
    earlier?.question ?? r.question,
    r.answer,
    r.choices,
    earlier?.hint ?? r.hint,
    r.explanation,
  ]);
}

String _puzzleSaved(Puzzle p, _Save save, {String? answer}) {
  final earlier = save == _Save.prePhase3b
      ? puzzleClueWordingRevisions[p.id] ?? const <String, ClueWording>{}
      : const <String, ClueWording>{};
  return jsonEncode([
    p.id,
    p.level,
    p.rows,
    for (final (direction, clues) in [
      ('across', p.acrossClues),
      ('down', p.downClues),
    ])
      [
        for (final (i, clue) in clues.indexed)
          [
            clue.number,
            clue.row,
            clue.column,
            direction == 'across' && i == 0
                ? answer ?? clue.answer
                : clue.answer,
            earlier['$direction:${clue.number}']?.clue ?? clue.clue,
            earlier['$direction:${clue.number}']?.hint ?? clue.hint,
          ],
      ],
  ]);
}

String _practiceSaved(_Save save) => contentSignature([
  for (final level in const KidsQuestionService().getLevels())
    [
      level.name,
      for (final q in level.questions)
        [
          q.prompt,
          q.answer,
          q.options,
          save == _Save.prePhase3b
              ? practiceHintRevisions[q.prompt] ?? q.hint
              : q.hint,
          q.englishHint,
        ],
    ],
]);

Map<String, dynamic> _board(Puzzle puzzle, String signature, int hints) {
  final clue = puzzle.acrossClues.first;
  final cell = clue.row * puzzle.gridSize + clue.column;
  return {
    'id': puzzle.id,
    'signature': signature,
    'cells': [
      for (var i = 0; i < puzzle.gridSize * puzzle.gridSize; i++)
        i == cell ? puzzle.answerAt(clue.row, clue.column) : '',
    ],
    'direction': 'across',
    'clue': clue.number,
    'cell': cell,
    'hints': hints,
    'complete': false,
  };
}

Future<void> _mount(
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

void main() {
  late List<KidsLearningActivity> activities;
  late List<KidsLearningQuestion> questions;
  late List<Riddle> riddles;
  late List<Puzzle> puzzles;
  setUpAll(() async {
    activities = const KidsLearningService().getActivities();
    questions = [for (final a in activities) ...a.questions];
    riddles = await const LocalRiddleRepository().load();
    puzzles = await const LocalPuzzleRepository().getPuzzles();
  });

  group('OD-14 shared missing-letter instruction', () {
    test('every completion question uses the clearer instruction', () {
      final completion = questions
          .where((q) => q.id.startsWith('completion-'))
          .toList();
      expect(completion, hasLength(33));
      for (final q in completion) {
        expect(q.prompt, startsWith(_currentCompletionPrompt), reason: q.id);
        expect(q.display, contains('_'), reason: q.id);
      }
      for (final q in questions) {
        expect(q.prompt, isNot(contains('తప్పిన అక్షర')), reason: q.id);
      }
    });

    test('answers saved under the earlier instruction stay valid, but '
        'nothing else is relaxed', () {
      final completion = questions.where((q) => q.id.startsWith('completion-'));
      for (final q in completion) {
        final earlier = _kidsSignature(q, prompt: _earlierPrompt(q.prompt));
        expect(earlier, isNot(q.progressSignature));
        expect(q.acceptsProgressSignature(earlier), isTrue, reason: q.id);
        expect(
          q.acceptsProgressSignature(
            _kidsSignature(
              q,
              prompt: _earlierPrompt(q.prompt),
              answer: '${q.answer}x',
            ),
          ),
          isFalse,
          reason: q.id,
        );
        expect(
          q.acceptsProgressSignature(
            _kidsSignature(q, prompt: 'తప్పు అక్షరాన్ని ఎంచుకోండి'),
          ),
          isFalse,
          reason: q.id,
        );
      }
      final meaning = questions.firstWhere((q) => q.id == 'meaning-water');
      expect(
        meaning.acceptsProgressSignature(
          _kidsSignature(meaning, prompt: _earlierCompletionPrompt),
        ),
        isFalse,
      );
    });
  });

  group('OD-15 English helper capitalisation', () {
    test('Kids English sentences start with a capital letter', () {
      final lowerStart = RegExp(r'^[a-z]');
      for (final q in questions) {
        expect(q.englishPrompt, isNot(matches(lowerStart)), reason: q.id);
        expect(q.englishExplanation, isNot(matches(lowerStart)), reason: q.id);
      }
      String explanation(String id) =>
          questions.firstWhere((q) => q.id == id).englishExplanation;
      expect(explanation('meaning-big'), 'Big is the opposite of small.');
      expect(explanation('meaning-end'), 'End is the opposite of beginning.');
      expect(
        explanation('meaning-truth'),
        'Truth and truthfulness have similar meanings.',
      );
      expect(explanation('meaning-water'), 'నీరు and జలం both mean water.');
    });

    test('only the listed explanations accept their exact earlier wording', () {
      for (final MapEntry(key: id, value: earlier)
          in _earlierExplanations.entries) {
        final q = questions.firstWhere((q) => q.id == id);
        expect(
          q.englishExplanation,
          earlier[0].toUpperCase() + earlier.substring(1),
        );
        expect(
          q.acceptsProgressSignature(
            _kidsSignature(q, englishExplanation: earlier),
          ),
          isTrue,
          reason: id,
        );
      }
      final mango = questions.firstWhere((q) => q.id == 'picture-mango');
      expect(mango.englishExplanation, 'A mango is a fruit.');
      expect(
        mango.acceptsProgressSignature(
          _kidsSignature(mango, englishExplanation: 'a mango is a fruit.'),
        ),
        isFalse,
      );
    });
  });

  group('OD-16 crossword screen-reader labels', () {
    testWidgets('cells name their row, column and clue start without '
        'revealing letters', (tester) async {
      final semantics = tester.ensureSemantics();
      final puzzle = puzzles.firstWhere((p) => p.id == 5);
      final controllers = List.generate(
        puzzle.gridSize,
        (_) => List.generate(puzzle.gridSize, (_) => TextEditingController()),
      );
      final first = puzzle.acrossClues.first;
      final firstIndex = first.row * puzzle.gridSize + first.column;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CrosswordGrid(
                puzzle: puzzle,
                controllers: controllers,
                selectedCellIndex: firstIndex,
                selectedCells: const [],
                onCellSelected: (_) {},
                incorrectCells: {firstIndex},
                correctCells: {firstIndex + 1},
              ),
            ),
          ),
        ),
      );
      final labels = <String, String>{};
      final cells = find.bySemanticsLabel(RegExp('^అడ్డ వరుస'));
      for (final element in cells.evaluate()) {
        final node = tester.getSemantics(
          find.byElementPredicate((candidate) => candidate == element),
        );
        labels[node.label] = node.value;
      }

      final playable = [
        for (var r = 0; r < puzzle.gridSize; r++)
          for (var c = 0; c < puzzle.gridSize; c++)
            if (!puzzle.isBlocked(r, c)) (r, c),
      ];
      expect(labels, hasLength(playable.length));
      final format = RegExp(
        r'^అడ్డ వరుస (\d+), నిలువు వరుస (\d+)'
        r'(, పదం (\d+) మొదలు)?(, తప్పు అక్షరం)?(, సరైన పదం)?'
        r' / Row \1, column \2(, start of clue \4)?(, incorrect letter)?'
        r'(, correct word)?$',
      );
      final answers = [
        for (final clue in [...puzzle.acrossClues, ...puzzle.downClues])
          clue.answer,
      ];
      for (final MapEntry(key: label, value: value) in labels.entries) {
        expect(label, matches(format));
        expect(label, isNot(contains('సూచన')));
        expect(value, 'ఖాళీ / Empty');
        for (final answer in answers) {
          expect(label, isNot(contains(answer)));
        }
      }
      final clueStarts = {
        for (final clue in [...puzzle.acrossClues, ...puzzle.downClues])
          (clue.row, clue.column): clue.number,
      };
      for (final MapEntry(key: (row, column), value: number)
          in clueStarts.entries) {
        expect(
          labels.keys.where(
            (label) =>
                label.startsWith(
                  'అడ్డ వరుస ${row + 1}, నిలువు వరుస ${column + 1}, '
                  'పదం $number మొదలు',
                ) &&
                label.contains('start of clue $number'),
          ),
          hasLength(1),
        );
      }
      expect(
        labels.keys.where((l) => l.contains('తప్పు అక్షరం')).single,
        endsWith('incorrect letter'),
      );
      expect(
        labels.keys.where((l) => l.contains('సరైన పదం')).single,
        endsWith('correct word'),
      );
      semantics.dispose();
    });
  });

  group('OD-22 UI terminology', () {
    testWidgets('failed puzzle loading uses the app-wide spelling and '
        'Telugu-first Retry', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: PadakeliScreen(repository: _BrokenPuzzles())),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('పదకేళిని లోడ్ చేయలేకపోయాము. మళ్లీ ప్రయత్నించండి.'),
        findsOneWidget,
      );
      expect(find.text('మళ్లీ ప్రయత్నించండి / Retry'), findsOneWidget);
    });

    testWidgets('Settings offers Retry saving with the app save term', (
      tester,
    ) async {
      final progress = LearningProgress(_ReadOnlyStore(), autoSave: false);
      addTearDown(progress.dispose);
      progress.setSetting('dailyGoal', 4);
      await progress.flush();
      expect(progress.canRetrySave, isTrue);
      await _mount(tester, progress, const SettingsScreen());
      final retry = find.text('మళ్లీ భద్రపరచు / Retry saving');
      await tester.ensureVisible(retry);
      expect(retry, findsOneWidget);
      expect(find.textContaining('సేవ్'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('saved progress across wording revisions', () {
    for (final save in _Save.values) {
      testWidgets('a ${save.name} save keeps every kind of progress and '
          'adopts current signatures', (tester) async {
        final changedKids = activities
            .where(
              (a) => a.questions.any(
                (q) => _kidsSaved(q, _Save.prePhase3b) != q.progressSignature,
              ),
            )
            .toList();
        expect(changedKids.length, greaterThanOrEqualTo(8));
        final classic = puzzles.firstWhere((p) => p.id == 5);
        final daily = puzzles.firstWhere((p) => p.id == 35);
        final practiceLevel = const KidsQuestionService()
            .getLevels()
            .firstWhere((l) => l.questions.any((q) => q.prompt == 'వి_నం'));
        final rewards = {
          for (final a in changedKids) 'activity:${a.id}': '2026-12-20',
          'classic:5': '2026-12-20',
          'daily:2026-12-21': '2026-12-21',
        };
        final raw = {
          'version': 1,
          'settings': {'dailyGoal': 5, 'englishHelper': true},
          'sessions': {
            for (final a in changedKids)
              a.id: {
                'questionId': a.questions.last.id,
                'signature': _kidsSaved(a.questions.last, save),
                'solved': {
                  for (final q in a.questions) q.id: _kidsSaved(q, save),
                },
                'choice': null,
                'tiles': <int>[],
                'answerState': 'correct',
                'complete': true,
                'answerOrderSeed': 11,
              },
          },
          'activities': {for (final a in changedKids) a.id: '2026-12-20'},
          'puzzles': {'5': '2026-12-20', '35': '2026-12-21'},
          'rewards': rewards,
          'achievements': {'first-star': '2026-12-20'},
          'answers': {
            'kids:x:y:z': {
              'firstCorrect': true,
              'attempts': 1,
              'correct': true,
            },
          },
          'days': {
            '2026-12-20': {
              'activities': [for (final a in changedKids) a.id],
              'questions': ['kids:x:y:z'],
            },
          },
          'daily': {
            '2026-12-21': {'id': 35, 'repeat': false, 'poolSize': 50},
          },
          'boards': {
            'classic': _board(classic, _puzzleSaved(classic, save), 2),
            'daily:2026-12-21': _board(daily, _puzzleSaved(daily, save), 1),
          },
          'riddles': {
            'current': riddles.last.id,
            'answers': {
              for (final r in riddles)
                r.id: {'signature': _riddleSaved(r, save), 'solved': true},
            },
          },
          'practice': {
            'signature': _practiceSaved(save),
            'level': practiceLevel.name,
            'question': 'వి_నం',
            'score': 3,
            'choice': null,
            'scored': false,
            'complete': false,
            'levelComplete': false,
            'answerOrderSeed': 5,
          },
          'lastDestination': 'practice',
        };
        final store = MemoryLearningStore()..value = jsonEncode(raw);
        final progress = LearningProgress(
          store,
          autoSave: false,
          clock: () => DateTime(2026, 12, 28),
        );
        addTearDown(progress.dispose);
        await progress.load();
        expect(progress.recoveryNotice, isNull);
        expect(progress.storageError, isNull);
        expect(progress.dailyGoal, 5);
        expect(progress.stars, rewards.length);
        expect(
          progress.completedActivities,
          changedKids.map((a) => a.id).toSet(),
        );
        expect(progress.completedPuzzles, {'5', '35'});
        expect(progress.achievements, contains('first-star'));
        expect(progress.daily('2026-12-21')['id'], 35);

        for (final a in changedKids) {
          final session = KidsActivitySession(a, () {}, storage: progress);
          addTearDown(session.dispose);
          expect(session.complete, isTrue, reason: a.id);
          expect(session.score, a.questions.length, reason: a.id);
          progress.saveSession(a.id, session.snapshot());
        }

        final riddleProgress = RiddleProgress(
          riddles,
          savedMap(progress.riddles['answers']),
        );
        expect(riddleProgress.solvedCount, riddles.length);
        expect(
          riddleProgress.completedLevelCount,
          riddleProgress.levels.length,
        );
        expect(
          daily.acceptsProgressSignature(
            progress.board('daily:2026-12-21')['signature'],
          ),
          isTrue,
        );

        await _mount(tester, progress, const KidsGameScreen());
        expect(find.textContaining('Practice content changed'), findsNothing);
        expect(find.byKey(const ValueKey('kids-answer-క్షా')), findsOneWidget);

        await _mount(
          tester,
          progress,
          PadakeliScreen(repository: _Puzzles(puzzles)),
        );
        expect(find.textContaining('Saved content changed'), findsNothing);
        final grid = tester.widget<CrosswordGrid>(find.byType(CrosswordGrid));
        expect(grid.puzzle.id, classic.id);
        final clue = classic.acrossClues.first;
        expect(
          grid.controllers[clue.row][clue.column].text,
          classic.answerAt(clue.row, clue.column),
        );
        expect(progress.board('classic')['hints'], 2);
        await tester.pumpWidget(const SizedBox.shrink());

        await progress.flush();
        final written = jsonDecode(store.value!) as Map<String, dynamic>;
        expect(written.keys.toSet(), containsAll(raw.keys));
        expect(written['version'], 1);
        expect(written['rewards'], rewards);
        expect(written['achievements'], raw['achievements']);
        expect(written['daily'], raw['daily']);
        expect(written['answers'], raw['answers']);
        for (final a in changedKids) {
          expect((written['sessions'] as Map)[a.id]['solved'], {
            for (final q in a.questions) q.id: q.progressSignature,
          });
        }
        final reloaded = LearningProgress(store, autoSave: false);
        addTearDown(reloaded.dispose);
        await reloaded.load();
        expect(reloaded.recoveryNotice, isNull);
        for (final a in changedKids) {
          expect(
            KidsActivitySession.hasSavedCompletion(a, reloaded.sessions[a.id]),
            isTrue,
            reason: a.id,
          );
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('content changes beyond wording still start fresh while other '
        'progress is kept', (tester) async {
      final progress = LearningProgress(MemoryLearningStore(), autoSave: false);
      addTearDown(progress.dispose);
      final activity = activities.firstWhere((a) => a.id == 'completion-0');
      final changed = activity.questions.first;
      progress.saveSession(activity.id, {
        'questionId': activity.questions.last.id,
        'signature': _kidsSaved(activity.questions.last, _Save.phase3b),
        'solved': {
          for (final q in activity.questions)
            q.id: q == changed
                ? _kidsSignature(
                    q,
                    prompt: _earlierPrompt(q.prompt),
                    answer: '${q.answer}x',
                  )
                : _kidsSaved(q, _Save.phase3b),
        },
        'choice': null,
        'tiles': <int>[],
        'answerState': 'correct',
        'complete': true,
        'answerOrderSeed': 3,
      });
      progress.completeActivity(activity.id);
      final session = KidsActivitySession(activity, () {}, storage: progress);
      addTearDown(session.dispose);
      expect(session.complete, isFalse);
      expect(session.score, activity.questions.length - 1);
      expect(session.question.id, changed.id);

      final riddle = riddles.first;
      expect(
        riddle.acceptsSignature(
          contentSignature([
            riddle.id,
            riddle.question,
            '${riddle.answer}x',
            riddle.choices,
            riddle.hint,
            riddle.explanation,
          ]),
        ),
        isFalse,
      );

      final puzzle = puzzles.firstWhere((p) => p.id == 5);
      progress.saveBoard(
        'classic',
        _board(puzzle, _puzzleSaved(puzzle, _Save.prePhase3b, answer: 'కల'), 2),
      );
      await _mount(
        tester,
        progress,
        PadakeliScreen(repository: _Puzzles(puzzles)),
      );
      expect(find.textContaining('Saved content changed'), findsOneWidget);
      expect(progress.completedActivities, contains(activity.id));
      expect(progress.stars, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
