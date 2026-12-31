import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/diagnostics.dart';

import '../app/theme/app_colors.dart';
import '../core/app_settings_controller.dart';
import '../core/learning_progress.dart';
import '../models/riddle.dart';
import '../services/riddle_repository.dart';
import '../widgets/engagement_motion.dart';
import '../widgets/kids_learning_text.dart';
import '../widgets/learning_action_footer.dart';
import '../widgets/premium_telugu_text.dart';
import '../widgets/special_achievement_celebration.dart';

class RiddlesScreen extends StatefulWidget {
  const RiddlesScreen({
    this.repository = const LocalRiddleRepository(),
    this.resume = false,
    super.key,
  });

  final RiddleRepository repository;
  final bool resume;

  @override
  State<RiddlesScreen> createState() => _RiddlesScreenState();
}

class _RiddlesScreenState extends State<RiddlesScreen> {
  LearningProgress? _storage;
  List<Riddle>? _riddles;
  final _answers = <String, Map<String, dynamic>>{};
  final _replayAnswers = <String, Map<String, dynamic>>{};
  int _replayRound = 0;
  int? _replayReturnIndex;
  int _index = 0;
  String? _error;
  bool _reviewOpen = false;
  bool _freshCompletion = false;
  late bool _showJourney;
  final _milestoneKey = GlobalKey();
  final _feedbackKey = GlobalKey();

  /// English Helper (shared app setting); off shows Telugu-only labels.
  bool _english = true;
  String _t(String telugu, String english) =>
      _english ? '$telugu / $english' : telugu;
  RiddleEnglish? _englishOf(Riddle riddle) => _english ? riddle.english : null;

  Riddle get _current => _riddles![_index];
  bool get _replaying => _replayAnswers.isNotEmpty;
  Map<String, dynamic> _record(Riddle riddle) =>
      _replayAnswers[riddle.id] ?? _answers[riddle.id]!;
  bool _solved(Riddle riddle) => _answers[riddle.id]!['solved'] == true;
  bool _answered(Riddle riddle) => _record(riddle)['solved'] == true;
  RiddleProgress get _progress => RiddleProgress(_riddles!, _answers);
  int get _solvedCount => _progress.solvedCount;
  List<RiddleLevel> get _levels => _progress.levels;
  List<Riddle> _levelRiddles(RiddleLevel level) => _progress.riddlesIn(level);
  bool _levelComplete(RiddleLevel level) => _progress.isLevelComplete(level);
  bool _roundComplete(RiddleLevel level) =>
      _levelRiddles(level).every(_answered);
  bool _unlocked(RiddleLevel level) => _progress.isUnlocked(level);

  @override
  void initState() {
    super.initState();
    _showJourney = !widget.resume;
    _storage = context.read<LearningProgress?>();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _riddles = null;
    });
    try {
      final riddles = await widget.repository.load();
      if (riddles.isEmpty ||
          riddles.map((riddle) => riddle.id).toSet().length != riddles.length) {
        throw const FormatException('Invalid riddle collection.');
      }
      for (final riddle in riddles) {
        riddle.validate();
      }
      if (!mounted) return;
      final saved = _storage?.riddles ?? <String, dynamic>{};
      final answers = savedMap(saved['answers']);
      _answers.clear();
      for (final riddle in riddles) {
        final record = savedMap(answers[riddle.id]);
        final matches = riddle.acceptsSignature(record['signature']);
        final tried = record['tried'];
        final hidden = record['hidden'];
        _answers[riddle.id] = {
          'signature': riddle.signature,
          'solved': matches && record['solved'] == true,
          'hint': matches && record['hint'] == true,
          'tried': matches && tried is List
              ? tried
                    .whereType<String>()
                    .where(riddle.choices.contains)
                    .toSet()
                    .toList()
              : <String>[],
          if (matches &&
              hidden is String &&
              hidden != riddle.answer &&
              riddle.choices.contains(hidden))
            'hidden': hidden,
        };
      }
      _index = riddles.indexWhere((riddle) => riddle.id == saved['current']);
      if (_index < 0) {
        _index = riddles.indexWhere((riddle) => !_solved(riddle));
        if (_index < 0) _index = riddles.length - 1;
      }
      setState(() {
        _riddles = riddles;
        if (!_unlocked(_current.level)) {
          final first = _levels.firstWhere((level) => !_levelComplete(level));
          _index = riddles.indexWhere(
            (riddle) => riddle.level == first && !_solved(riddle),
          );
        }
      });
      _persist();
    } on Exception catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'Riddle content',
        ),
      );
      if (mounted) {
        setState(
          () => _error =
              'పొడుపు కథలు తెరవలేకపోయాం. మళ్లీ ప్రయత్నించండి.\nCould not load riddles. Please retry.',
        );
      }
    }
  }

  void _persist() {
    context.read<Diagnostics?>()?.location(
      DiagnosticScreen.riddles,
      level: _showJourney ? null : _current.level.index + 1,
    );
    if (_replaying) return;
    _storage?.saveRiddles({
      'current': _current.id,
      'answers': {
        for (final entry in _answers.entries)
          entry.key: Map<String, dynamic>.of(entry.value),
      },
    });
  }

  void _choose(Riddle riddle, String choice) {
    if (_showJourney || !identical(riddle, _current) || _answered(riddle)) {
      return;
    }
    final record = _record(riddle);
    final tried = List<String>.from(record['tried'] as List);
    if (tried.contains(choice) || record['hidden'] == choice) return;
    setState(() {
      record['tried'] = [...tried, choice];
      record['solved'] = choice == riddle.answer;
      _freshCompletion = _roundComplete(riddle.level);
    });
    _persist();
    if (choice == riddle.answer && !_roundComplete(riddle.level)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final feedback = _feedbackKey.currentContext;
        if (mounted && feedback != null && identical(riddle, _current)) {
          Scrollable.ensureVisible(
            feedback,
            alignment: 0.2,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
    if (_roundComplete(riddle.level)) {
      final round = _replayRound;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final milestone = _milestoneKey.currentContext;
        if (mounted &&
            milestone != null &&
            !_showJourney &&
            round == _replayRound &&
            identical(riddle, _current)) {
          Scrollable.ensureVisible(
            milestone,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  void _hint(Riddle riddle) {
    if (_showJourney ||
        !identical(riddle, _current) ||
        _answered(riddle) ||
        _record(riddle)['hint'] == true) {
      return;
    }
    final record = _record(riddle);
    final tried = record['tried'] as List;
    final hidden = _choices(riddle)
        .where((choice) => choice != riddle.answer && !tried.contains(choice))
        .lastOrNull;
    setState(() {
      record['hint'] = true;
      if (hidden != null) record['hidden'] = hidden;
    });
    _persist();
  }

  void _next(Riddle riddle) {
    if (_showJourney ||
        !identical(riddle, _current) ||
        !_answered(riddle) ||
        _roundComplete(riddle.level)) {
      return;
    }
    final group = _levelRiddles(riddle.level);
    final next =
        group.skip(group.indexOf(riddle) + 1).firstOrNull ??
        group.firstWhere((item) => !_answered(item));
    setState(() {
      _index = _riddles!.indexOf(next);
    });
    _persist();
  }

  void _openLevel(RiddleLevel level) {
    if (!_unlocked(level)) return;
    final group = _levelRiddles(level);
    final next =
        group.where((riddle) => !_solved(riddle)).firstOrNull ??
        (_current.level == level ? _current : group.first);
    setState(() {
      _replayAnswers.clear();
      _freshCompletion = false;
      _replayReturnIndex = null;
      _index = _riddles!.indexOf(next);
      _showJourney = false;
    });
    _persist();
  }

  void _playAgain(Riddle riddle) {
    if (_showJourney ||
        !identical(riddle, _current) ||
        !_roundComplete(riddle.level)) {
      return;
    }
    final group = _levelRiddles(riddle.level);
    setState(() {
      _replayReturnIndex ??= _index;
      _freshCompletion = false;
      _replayRound++;
      _replayAnswers
        ..clear()
        ..addAll({
          for (final item in group)
            item.id: {'solved': false, 'hint': false, 'tried': <String>[]},
        });
      _index = _riddles!.indexOf(group.first);
    });
  }

  void _showLevels() {
    setState(() {
      _index = _replayReturnIndex ?? _index;
      _replayReturnIndex = null;
      _replayAnswers.clear();
      _freshCompletion = false;
      _showJourney = true;
    });
    context.read<Diagnostics?>()?.location(DiagnosticScreen.riddles);
  }

  void _nextLevel(Riddle riddle) {
    if (_showJourney ||
        !identical(riddle, _current) ||
        !_roundComplete(riddle.level)) {
      return;
    }
    final position = _levels.indexOf(riddle.level);
    if (position + 1 < _levels.length) {
      _openLevel(_levels[position + 1]);
    }
  }

  List<String> _choices(Riddle riddle) {
    final seed = riddle.id.codeUnits.fold(
      0,
      (value, unit) => (value * 31 + unit) & 0x7fffffff,
    );
    final choices = [...riddle.choices]..remove(riddle.answer);
    choices.shuffle(Random(seed));
    choices.insert(_index % 4, riddle.answer);
    return choices;
  }

  Future<void> _review() async {
    if (_reviewOpen || _solvedCount == 0) return;
    _reviewOpen = true;
    final solved = _riddles!.where(_solved).toList();
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            key: const ValueKey('riddle-review'),
            appBar: _appBar(context, 'సమాధానాల సమీక్ష'),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.fact_check_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: PremiumTeluguText(
                              _t(
                                'సాధించిన పొడుపులు మాత్రమే',
                                'Solved riddles only',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      for (final riddle in solved) _reviewCard(context, riddle),
                    ],
                  ),
                ),
              ),
            ),
            bottomNavigationBar: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey('riddle-review-done'),
                        style: _primaryActionStyle(context),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.check_rounded),
                        label: PremiumTeluguText(_t('పూర్తయింది', 'Done')),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      _reviewOpen = false;
    }
  }

  ButtonStyle _primaryActionStyle(BuildContext context) =>
      FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      );

  Widget _reviewCard(BuildContext context, Riddle riddle) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final success = dark
        ? AppColors.darkSuccessForeground
        : AppColors.successForeground;
    return Semantics(
      container: true,
      child: Container(
        key: ValueKey('riddle-review-${riddle.id}'),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: dark ? 0.12 : 0.05),
              offset: const Offset(0, 3),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _numberBadge(context, _riddles!.indexOf(riddle) + 1),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PremiumTeluguText(
                        riddle.question,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_englishOf(riddle) case final english?)
                        _englishLine(context, english.question),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.check_circle_rounded, color: success, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: PremiumTeluguText(
                    switch (_englishOf(riddle)?.words[riddle.answer]) {
                      final word? => '${riddle.answer} · $word',
                      null => riddle.answer,
                    },
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PremiumTeluguText(
              riddle.explanation,
              style: theme.textTheme.bodyMedium,
            ),
            if (_englishOf(riddle) case final english?)
              _englishLine(context, english.explanation),
          ],
        ),
      ),
    );
  }

  Widget _numberBadge(BuildContext context, int number) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.10),
            scheme.surface,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$number',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _reviewButton(BuildContext context, {bool primary = false}) {
    const label = KidsLearningText.control(
      'సమాధానాల సమీక్ష',
      english: 'Review answers',
      followsHelper: true,
    );
    if (primary) {
      return FilledButton.icon(
        key: const ValueKey('riddle-review-answers'),
        style: _primaryActionStyle(context),
        onPressed: _review,
        icon: const Icon(Icons.fact_check_outlined),
        label: label,
      );
    }
    return OutlinedButton.icon(
      key: const ValueKey('riddle-review-answers'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: _review,
      icon: const Icon(Icons.fact_check_outlined),
      label: label,
    );
  }

  Widget _journey(BuildContext context, LearningProgress? storage) {
    final theme = Theme.of(context);
    final progress = _progress;
    final colors = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: theme.brightness,
    );
    return SingleChildScrollView(
      key: const ValueKey('riddle-journey'),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                key: const ValueKey('riddle-journey-summary'),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PremiumTeluguText(
                      'పొడుపుల యాత్ర',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PremiumTeluguText(
                      _solvedCount == _riddles!.length
                          ? 'భలే! యాత్ర పూర్తయింది!'
                          : 'ఒక్కో పొడుపుతో ముందడుగు వేయండి!',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '$_solvedCount / ${_riddles!.length} · సాధించిన పొడుపులు',
                      key: const ValueKey('riddle-journey-solved'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: _solvedCount / _riddles!.length,
                      color: colors.primary,
                      backgroundColor: colors.primary.withValues(alpha: 0.16),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(6),
                      semanticsLabel:
                          '$_solvedCount of ${_riddles!.length} riddles solved.',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${progress.completedLevelCount} / ${progress.levels.length} '
                      'స్థాయులు పూర్తి${_english ? ' · Levels complete' : ''}',
                      key: const ValueKey('riddle-journey-levels'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              for (final level in _levels) ...[
                _levelTile(context, level),
                const SizedBox(height: 12),
              ],
              if (storage?.storageError != null ||
                  storage?.recoveryNotice != null) ...[
                const SizedBox(height: 12),
                Text(storage!.storageError ?? storage.recoveryNotice!),
              ],
              if (_solvedCount > 0) ...[
                const SizedBox(height: 16),
                _reviewButton(context),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _levelTile(BuildContext context, RiddleLevel level) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final group = _levelRiddles(level);
    final count = group.where(_solved).length;
    final done = count == group.length;
    final unlocked = _unlocked(level);
    final active = unlocked && !done;
    final dark = theme.brightness == Brightness.dark;
    final accent = switch (level) {
      RiddleLevel.spark => dark ? scheme.primary : AppColors.actionBlue,
      RiddleLevel.trail => dark ? scheme.tertiary : AppColors.purple,
      RiddleLevel.hero => dark ? AppColors.gold : AppColors.deepOrange,
      RiddleLevel.nature =>
        dark ? AppColors.darkSuccessForeground : AppColors.successForeground,
      RiddleLevel.mysteries => dark ? scheme.tertiary : AppColors.pink,
      RiddleLevel.champion => dark ? AppColors.gold : AppColors.deepBlue,
      RiddleLevel.garden =>
        dark ? AppColors.darkSuccessForeground : AppColors.successForeground,
      RiddleLevel.workshop => dark ? scheme.tertiary : AppColors.purple,
      RiddleLevel.sky => dark ? scheme.primary : AppColors.actionBlue,
      RiddleLevel.home ||
      RiddleLevel.kitchen ||
      RiddleLevel.celebrations => dark ? AppColors.gold : AppColors.deepOrange,
      RiddleLevel.school ||
      RiddleLevel.digital ||
      RiddleLevel.language => dark ? scheme.tertiary : AppColors.purple,
      RiddleLevel.wildlife =>
        dark ? AppColors.darkSuccessForeground : AppColors.successForeground,
      RiddleLevel.journeys ||
      RiddleLevel.science ||
      RiddleLevel.horizons => dark ? scheme.primary : AppColors.actionBlue,
      RiddleLevel.reasoning => dark ? AppColors.gold : AppColors.deepBlue,
    };
    final icon = switch (level) {
      RiddleLevel.spark => Icons.bolt_rounded,
      RiddleLevel.trail => Icons.lightbulb_rounded,
      RiddleLevel.hero => Icons.emoji_events_rounded,
      RiddleLevel.nature => Icons.eco_rounded,
      RiddleLevel.mysteries => Icons.search_rounded,
      RiddleLevel.champion => Icons.workspace_premium_rounded,
      RiddleLevel.garden => Icons.local_florist_rounded,
      RiddleLevel.workshop => Icons.auto_fix_high_rounded,
      RiddleLevel.sky => Icons.nights_stay_rounded,
      RiddleLevel.home => Icons.home_rounded,
      RiddleLevel.school => Icons.school_rounded,
      RiddleLevel.kitchen => Icons.restaurant_rounded,
      RiddleLevel.wildlife => Icons.pets_rounded,
      RiddleLevel.journeys => Icons.explore_rounded,
      RiddleLevel.celebrations => Icons.celebration_rounded,
      RiddleLevel.science => Icons.science_rounded,
      RiddleLevel.digital => Icons.computer_rounded,
      RiddleLevel.language => Icons.menu_book_rounded,
      RiddleLevel.reasoning => Icons.psychology_rounded,
      RiddleLevel.horizons => Icons.public_rounded,
    };
    final status = !unlocked
        ? _t('ముందరి స్థాయి పూర్తి చేయండి', 'Complete the previous level')
        : done
        ? _t('పూర్తి!', 'Complete!')
        : count > 0
        ? _t('కొనసాగిద్దాం!', 'Continue')
        : _t('మొదలుపెడదాం!', 'Let’s begin');
    return OutlinedButton(
      key: ValueKey('riddle-level-${level.name}'),
      onPressed: unlocked ? () => _openLevel(level) : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        disabledForegroundColor: scheme.onSurfaceVariant,
        backgroundColor: Color.alphaBlend(
          accent.withValues(alpha: active ? 0.10 : 0.03),
          scheme.surface,
        ),
        side: BorderSide(
          color: unlocked
              ? Color.alphaBlend(
                  accent.withValues(alpha: active ? 0.50 : 0.18),
                  scheme.surface,
                )
              : scheme.outlineVariant,
          width: active ? 1.5 : 1,
        ),
        padding: EdgeInsets.all(active ? 18 : 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: unlocked ? 0.12 : 0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 24, color: accent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PremiumTeluguText(
                      '${_levels.indexOf(level) + 1}. ${level.title}',
                      style:
                          (active
                                  ? theme.textTheme.titleLarge
                                  : theme.textTheme.titleMedium)
                              ?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                    if (_english)
                      Text(
                        level.englishTitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      '$count / ${group.length} · $status',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                !unlocked
                    ? Icons.lock_outline_rounded
                    : done
                    ? Icons.check_circle_rounded
                    : Icons.arrow_forward_rounded,
                color: unlocked ? accent : scheme.onSurfaceVariant,
              ),
            ],
          ),
          if (active) ...[
            const SizedBox(height: 16),
            PremiumTeluguText(
              level.invitation,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: count / group.length,
              color: accent,
              backgroundColor: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(6),
              minHeight: 5,
              semanticsLabel:
                  '${level.englishTitle}: $count of ${group.length}',
            ),
          ],
        ],
      ),
    );
  }

  Widget _completionBanner(BuildContext context) {
    final theme = Theme.of(context);
    final riddle = _current;
    final complete = _solvedCount == _riddles!.length;
    final position = _levels.indexOf(riddle.level);
    final hasNext = position + 1 < _levels.length;
    final group = _levelRiddles(riddle.level);
    return Column(
      key: _milestoneKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: PremiumTeluguText(
            _replaying
                ? 'భలే! మళ్లీ సాధించారు!'
                : complete
                ? 'అన్ని పొడుపులు సాధించారు!'
                : 'అద్భుతం! ${riddle.level.title} పూర్తి!',
            key: ValueKey(
              _replaying
                  ? 'riddle-replay-complete'
                  : complete
                  ? 'riddles-complete'
                  : 'riddle-level-complete',
            ),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (_english) ...[
          const SizedBox(height: 6),
          Text(
            _replaying
                ? 'Replay complete!'
                : complete
                ? 'Collection complete!'
                : 'Level complete!',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 8),
        SpecialAchievementCelebration(
          key: const ValueKey('riddle-completion-motion'),
          completed: true,
          animate: _freshCompletion,
        ),
        const SizedBox(height: 8),
        PremiumTeluguText(
          riddle.level.celebration,
          style: theme.textTheme.bodyMedium,
        ),
        PremiumTeluguText(
          '${group.length} / ${group.length} · ${riddle.level.title}',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (hasNext) ...[const SizedBox(height: 12), _reviewButton(context)],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const ValueKey('riddle-play-again'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () => _playAgain(riddle),
          icon: const Icon(Icons.replay_rounded),
          label: PremiumTeluguText(_t('మళ్లీ ఆడుదాం', 'Play again')),
        ),
      ],
    );
  }

  Widget _completionAction(BuildContext context) {
    final riddle = _current;
    if (_levels.indexOf(riddle.level) + 1 == _levels.length) {
      return _reviewButton(context, primary: true);
    }
    return FilledButton.icon(
      key: const ValueKey('riddle-next-level'),
      style: _primaryActionStyle(context),
      onPressed: () => _nextLevel(riddle),
      icon: const Icon(Icons.arrow_forward_rounded),
      label: const KidsLearningText.control(
        'తరువాతి స్థాయి',
        english: 'Next level',
        followsHelper: true,
      ),
    );
  }

  bool _golden(Riddle riddle) =>
      _answered(riddle) &&
      (_record(riddle)['tried'] as List).length == 1 &&
      _record(riddle)['hint'] != true;

  Widget _answerFeedback(BuildContext context, Riddle riddle) {
    final theme = Theme.of(context);
    final golden = _golden(riddle);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF4C2), Color(0xFFFFFBEF)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.gold, width: 2),
        ),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Image.asset(
                'assets/artwork/home/parrot-celebrate.png',
                height: 104,
              ),
            ),
            PremiumTeluguText(
              golden
                  ? _t('శభాష్! మొదటి సారే! 🎉', 'First try!')
                  : _t('భలే! కనిపెట్టేశావు! 🎉', 'Correct!'),
              key: const ValueKey('riddle-correct'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  PremiumTeluguText(
                    riddle.answer,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (_englishOf(riddle)?.words[riddle.answer] case final word?)
                    Text(
                      word,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PremiumTeluguText(
              riddle.explanation,
              key: const ValueKey('riddle-explanation'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF33405C),
              ),
            ),
            if (_englishOf(riddle) case final english?)
              _englishLine(
                context,
                english.explanation,
                color: const Color(0xFF33405C),
                center: true,
                key: const ValueKey('riddle-explanation-english'),
              ),
            const SizedBox(height: 10),
            PremiumTeluguText(
              golden
                  ? _t('✨ బంగారు మామిడి పండు నీ బుట్టలో!', 'Golden mango!')
                  : _t('🥭 మామిడి పండు నీ బుట్టలో!', 'A mango for you!'),
              key: const ValueKey('riddle-mango-earned'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.deepOrange,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _englishLine(
    BuildContext context,
    String text, {
    Color? color,
    bool center = false,
    Key? key,
  }) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      text,
      key: key,
      textAlign: center ? TextAlign.center : TextAlign.start,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
        fontStyle: FontStyle.italic,
      ),
    ),
  );

  Widget _basket(BuildContext context, List<Riddle> group) {
    final filled = group.where(_answered).length;
    return Semantics(
      label: 'మామిడి బుట్ట / Mango basket: $filled of ${group.length}',
      child: ExcludeSemantics(
        child: Container(
          key: const ValueKey('riddle-basket'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F7EF),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final item in group)
                Container(
                  key: ValueKey(
                    'riddle-mango-${item.id}-${_answered(item)
                        ? _golden(item)
                              ? 'gold'
                              : 'full'
                        : 'empty'}',
                  ),
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _answered(item)
                        ? const Color(0xFFFFF3C4)
                        : Colors.white,
                    border: Border.all(
                      color: _golden(item)
                          ? AppColors.gold
                          : const Color(0xFFB9E6D3),
                      width: _golden(item) ? 2.5 : 1.5,
                    ),
                  ),
                  child: Text(
                    _answered(item) ? '🥭' : '',
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _parrotAsks(BuildContext context, Riddle riddle) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tried = (_record(riddle)['tried'] as List).length;
    final hinted = _record(riddle)['hint'] == true;
    const nudges = [
      ('దగ్గరికి వచ్చావు! మళ్లీ చదువు 🤔', 'So close! Read it again.'),
      ('ఊహూ… ఇంకొక్కసారి ఆలోచించు!', 'Not quite. Think once more!'),
      ('పర్లేదు! మిగిలిన వాటిలో ఉంది 😊', 'It is one of the others!'),
    ];
    final (nudgeTelugu, nudgeEnglish) =
        nudges[max(0, tried - 1) % nudges.length];
    final bubble = Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
          bottomRight: Radius.circular(24),
          bottomLeft: Radius.circular(6),
        ),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PremiumTeluguText(
            '🦜 చిలుక అడుగుతోంది',
            style: theme.textTheme.labelLarge?.copyWith(
              color: const Color(0xFF00796B),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          PremiumTeluguText(
            riddle.question,
            key: ValueKey('riddle-question-${riddle.id}'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_englishOf(riddle) case final english?) ...[
            const SizedBox(height: 6),
            Text(
              english.question,
              key: const ValueKey('riddle-question-english'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (hinted && !_answered(riddle)) ...[
            const SizedBox(height: 10),
            _nudge(
              context,
              icon: '🤫',
              text: switch (_englishOf(riddle)) {
                final english? => '${riddle.hint}\n${english.hint}',
                null => riddle.hint,
              },
              key: const ValueKey('riddle-hint-text'),
            ),
          ],
          if (tried > 0 && !_answered(riddle)) ...[
            const SizedBox(height: 10),
            _nudge(
              context,
              icon: '🦜',
              text: _english ? '$nudgeTelugu\n$nudgeEnglish' : nudgeTelugu,
              key: const ValueKey('riddle-try-again'),
            ),
          ],
        ],
      ),
    );
    final parrot = ExcludeSemantics(
      child: Image.asset(
        _answered(riddle)
            ? 'assets/artwork/home/parrot-celebrate.png'
            : 'assets/artwork/home/parrot-welcome.png',
        key: const ValueKey('riddle-parrot'),
        width: 84,
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(16) > 24) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [parrot, bubble],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        parrot,
        const SizedBox(width: 6),
        Expanded(child: bubble),
      ],
    );
  }

  Widget _nudge(
    BuildContext context, {
    required String icon,
    required String text,
    required Key key,
  }) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: PremiumTeluguText(
              text,
              key: key,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _choiceGrid(BuildContext context, Riddle riddle) {
    final choices = _choices(riddle);
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        final columns = largeText
            ? 1
            : constraints.maxWidth >= 700
            ? 4
            : 2;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (position, choice) in choices.indexed)
              SizedBox(width: width, child: _option(riddle, choice, position)),
          ],
        );
      },
    );
  }

  Widget _askFamily(BuildContext context, Riddle riddle) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('riddle-ask-family'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.teal, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PremiumTeluguText(
            'ఇప్పుడు నీ వంతు — ఇంట్లో వాళ్లని అడుగు!',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (_english)
            Text(
              'Your turn: ask your family!',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F7EF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                PremiumTeluguText(
                  riddle.question,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_englishOf(riddle) case final english?)
                  _englishLine(
                    context,
                    english.question,
                    color: const Color(0xFF33405C),
                    center: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          PremiumTeluguText(
            'జవాబు నీకు తెలుసు — వాళ్లు చెప్పాక చూపించు 😉',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('riddle-share-family'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 52),
              backgroundColor: const Color(0xFF1FAF5A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => _shareRiddle(riddle),
            icon: const Icon(Icons.share_rounded),
            label: PremiumTeluguText(_t('కుటుంబానికి పంపు', 'Share')),
          ),
        ],
      ),
    );
  }

  Future<void> _shareRiddle(Riddle riddle) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              '🦜 పొడుపు కథ!\n${riddle.question}\n'
              '${switch (_englishOf(riddle)) {
                final english? => '(${english.question})\n',
                null => '',
              }}'
              '\nచెప్పుకోండి చూద్దాం! — తెలుగు పదకేళి',
        ),
      );
    } on Exception catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'Riddle share',
        ),
      );
    }
  }

  AppBar _appBar(
    BuildContext context,
    String title, {
    bool backToLevels = false,
  }) => AppBar(
    backgroundColor: AppColors.deepBlue,
    foregroundColor: Colors.white,
    leading: backToLevels
        ? IconButton(
            key: const ValueKey('riddle-levels-back'),
            tooltip: _t('స్థాయులు', 'Levels'),
            onPressed: _showLevels,
            icon: const Icon(Icons.arrow_back_rounded),
          )
        : null,
    actions: [
      IconButton(
        key: const ValueKey('riddle-english-helper'),
        // Kept bilingual in both states so a non-Telugu reader can always
        // find the switch that turns English back on.
        tooltip: _english
            ? 'ఇంగ్లీష్ సహాయం దాచు / Hide English help'
            : 'ఇంగ్లీష్ సహాయం చూపు / Show English help',
        isSelected: _english,
        style: IconButton.styleFrom(
          backgroundColor: _english
              ? Colors.white.withValues(alpha: 0.22)
              : null,
        ),
        onPressed: () =>
            context.read<AppSettingsController>().setEnglishHelper(!_english),
        icon: const Icon(Icons.translate_rounded),
      ),
    ],
    toolbarHeight:
        (MediaQuery.textScalerOf(
                      context,
                    ).scale(Theme.of(context).textTheme.titleLarge!.fontSize!) *
                    1.8 +
                16)
            .clamp(64, double.infinity),
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: Colors.white,
        fontFamily: PremiumTeluguText.fontFamily,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final storage = context.watch<LearningProgress?>();
    _english = context.select<AppSettingsController?, bool>(
      (settings) => settings?.englishHelper ?? true,
    );
    final theme = Theme.of(context);
    final riddles = _riddles;
    final riddle = riddles == null ? null : _current;
    final levelDone = riddle != null && _roundComplete(riddle.level);
    final group = riddle == null ? <Riddle>[] : _levelRiddles(riddle.level);
    final levelSolved = group.where(_answered).length;
    return PopScope(
      canPop: _showJourney || riddles == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showLevels();
      },
      child: Scaffold(
        key: const ValueKey('riddles-screen'),
        bottomNavigationBar: !_showJourney && levelDone
            ? LearningActionFooter(child: _completionAction(context))
            : null,
        appBar: _appBar(
          context,
          'పొడుపు కథలు',
          backToLevels: !_showJourney && riddles != null,
        ),
        body: SafeArea(
          child: _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PremiumTeluguText(_error!),
                        FilledButton(
                          key: const ValueKey('riddles-retry'),
                          onPressed: _load,
                          child: PremiumTeluguText(
                            _t('మళ్లీ ప్రయత్నించండి', 'Retry'),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : riddles == null
              ? const Center(child: CircularProgressIndicator())
              : _showJourney
              ? _journey(context, storage)
              : SingleChildScrollView(
                  key: ValueKey('riddle-scroll-${_current.id}-$_replayRound'),
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: levelDone ? 640 : 1000,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (storage?.storageError != null ||
                              storage?.recoveryNotice != null) ...[
                            Text(
                              storage!.storageError ?? storage.recoveryNotice!,
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (levelDone) ...[
                            AnswerCharacterCelebration(
                              key: ValueKey(
                                'riddle-completion-${riddle.level.name}-$_replayRound',
                              ),
                              animate: _freshCompletion,
                              englishFollowsHelper: true,
                              completion: true,
                              child: _completionBanner(context),
                            ),
                            const SizedBox(height: 16),
                            _answerFeedback(context, _current),
                            const SizedBox(height: 16),
                            _askFamily(context, _current),
                          ] else ...[
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    PremiumTeluguText(
                                      '${_levels.indexOf(_current.level) + 1}. ${_current.level.title}',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    if (_replaying)
                                      PremiumTeluguText(
                                        _t('సాధన ఆట', 'Practice round'),
                                        key: const ValueKey(
                                          'riddle-replay-status',
                                        ),
                                        style: theme.textTheme.labelLarge,
                                      ),
                                    Text(
                                      '${group.indexOf(_current) + 1} / ${group.length} · సాధించినవి: $levelSolved',
                                      key: const ValueKey('riddle-progress'),
                                      style: theme.textTheme.labelLarge,
                                    ),
                                  ],
                                ),
                                _basket(context, group),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _parrotAsks(context, _current),
                            const SizedBox(height: 18),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                const PremiumTeluguText(
                                  'సమాధానం ఎంచుకోండి',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                if (_record(_current)['hint'] != true &&
                                    !_answered(_current))
                                  FilledButton.tonalIcon(
                                    key: const ValueKey('riddle-hint'),
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      backgroundColor: const Color(0xFFEDE4FF),
                                      foregroundColor: const Color(0xFF5B2CC9),
                                    ),
                                    onPressed: () => _hint(riddle!),
                                    icon: const Text('🦜'),
                                    label: PremiumTeluguText(
                                      _t('చెవిలో చెప్పు', 'Hint'),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _choiceGrid(context, _current),
                            if (_answered(_current)) ...[
                              const SizedBox(height: 18),
                              KeyedSubtree(
                                key: _feedbackKey,
                                child: _answerFeedback(context, _current),
                              ),
                              const SizedBox(height: 16),
                              if (!levelDone)
                                FilledButton(
                                  key: const ValueKey('riddle-next'),
                                  style: _primaryActionStyle(context),
                                  onPressed: () => _next(riddle!),
                                  child: PremiumTeluguText(
                                    _t('తరువాతి పొడుపు ➜', 'Next'),
                                  ),
                                ),
                            ],
                            if (_solvedCount > 0 && !levelDone) ...[
                              const SizedBox(height: 16),
                              _reviewButton(context),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _option(Riddle riddle, String choice, int position) {
    final correct = _answered(riddle) && choice == riddle.answer;
    final tried = (_record(riddle)['tried'] as List).contains(choice);
    final hidden =
        !_answered(riddle) && _record(riddle)['hidden'] == choice && !tried;
    const tints = [
      Color(0xFFFFE7A3),
      Color(0xFFC9F0FF),
      Color(0xFFFFD3DC),
      Color(0xFFD9F7C6),
    ];
    final muted = !correct && (tried || hidden || _answered(riddle));
    final background = correct
        ? const Color(0xFF7BE0A0)
        : muted
        ? const Color(0xFFE7EAF0)
        : tints[position % tints.length];
    final foreground = muted ? const Color(0xFF8A93A6) : AppColors.ink;
    return OutlinedButton(
      key: ValueKey('riddle-choice-$choice'),
      onPressed: _answered(riddle) || tried || hidden
          ? null
          : () => _choose(riddle, choice),
      style: OutlinedButton.styleFrom(
        foregroundColor: foreground,
        disabledForegroundColor: foreground,
        backgroundColor: background,
        disabledBackgroundColor: background,
        minimumSize: const Size(48, 96),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        elevation: muted ? 0 : 2,
        shadowColor: AppColors.navy.withValues(alpha: 0.25),
        side: BorderSide(
          color: correct ? const Color(0xFF1E9E55) : Colors.transparent,
          width: correct ? 3 : 0,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PremiumTeluguText(
                choice,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_englishOf(riddle)?.words[choice] case final word?)
                Text(
                  word,
                  key: ValueKey('riddle-choice-english-$choice'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (correct || tried)
            Positioned(
              top: -8,
              right: -4,
              child: Icon(
                correct ? Icons.check_circle_rounded : Icons.close_rounded,
                size: 20,
                color: correct ? const Color(0xFF14532D) : foreground,
                semanticLabel: correct
                    ? 'Correct answer'
                    : 'ఊహూ / Incorrect answer',
              ),
            ),
        ],
      ),
    );
  }
}
