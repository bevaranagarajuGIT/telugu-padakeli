import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/theme/app_colors.dart';
import '../core/kids_learning_controller.dart';
import '../models/kids_learning.dart';
import '../services/engagement_audio_manager.dart';
import '../services/pronunciation_audio_manager.dart';
import '../widgets/engagement_motion.dart';
import '../widgets/special_achievement_celebration.dart';
import '../widgets/kids_learning_text.dart';
import '../widgets/learning_action_footer.dart';
import '../widgets/pronunciation_button.dart';

class KidsActivityScreen extends StatefulWidget {
  const KidsActivityScreen({
    required this.session,
    this.learning,
    this.onNext,
    super.key,
  });
  final KidsActivitySession session;
  final KidsLearningController? learning;
  final VoidCallback? onNext;

  @override
  State<KidsActivityScreen> createState() => _KidsActivityScreenState();
}

class _KidsActivityScreenState extends State<KidsActivityScreen> {
  KidsActivitySession get session => widget.session;
  EngagementAudioManager? _audio;
  PronunciationAudioManager? _pronunciation;
  late KidsAnswerState _previousAnswer;
  late bool _previousComplete;
  int _feedbackRevision = 0;
  bool _freshFeedback = false;
  bool _freshCompletion = false;
  bool _leavingCompletion = false;
  final _scroll = ScrollController(keepScrollOffset: false);
  final _feedbackAnchor = GlobalKey();
  final _completionFocus = FocusNode(debugLabel: 'Activity completion heading');
  late int _previousIndex;

  bool get _hasQuestionAction =>
      session.answerState == KidsAnswerState.correct ||
      (session.activity.type != KidsActivityType.picture &&
          session.activity.type != KidsActivityType.letter);

  @override
  void initState() {
    super.initState();
    _previousIndex = session.index;
    _previousAnswer = session.answerState;
    _previousComplete = session.complete;
    session.addListener(_sessionChanged);
    if (!session.complete && session.answerState != KidsAnswerState.ready) {
      _revealFeedback();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context)) {
      for (final artwork in AnswerCharacterCelebration.artworks) {
        unawaited(precacheImage(artwork, context));
      }
    }
    _audio = context.read<EngagementAudioManager?>();
    _pronunciation = context.read<PronunciationAudioManager?>();
  }

  @override
  void didUpdateWidget(KidsActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session == session) return;
    oldWidget.session.removeListener(_sessionChanged);
    _stopAudio();
    _previousIndex = session.index;
    _previousAnswer = session.answerState;
    _previousComplete = session.complete;
    _freshFeedback = false;
    _freshCompletion = false;
    _leavingCompletion = false;
    _feedbackRevision++;
    session.addListener(_sessionChanged);
    if (!session.complete && session.answerState != KidsAnswerState.ready) {
      _revealFeedback();
    }
  }

  void _play(EngagementCue cue) => _audio?.play(
    cue,
    isForeground:
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true),
  );

  void _stopAudio() {
    _audio?.stop();
    _pronunciation?.stop();
  }

  void _leaveCompletion(VoidCallback action) {
    if (!session.complete || _leavingCompletion) return;
    setState(() => _leavingCompletion = true);
    _stopAudio();
    action();
  }

  void _sessionChanged() {
    _pronunciation?.stop();
    if (session.complete != _previousComplete ||
        session.index != _previousIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_scroll.hasClients) _scroll.jumpTo(0);
        if (session.complete) _completionFocus.requestFocus();
      });
    }
    if (session.complete && !_previousComplete) {
      _freshCompletion = true;
      _play(
        session.earnedStarOnCompletion
            ? EngagementCue.reward
            : EngagementCue.completion,
      );
    } else if (!session.complete) {
      _freshCompletion = false;
      if (session.answerState != _previousAnswer &&
          session.answerState != KidsAnswerState.ready) {
        _feedbackRevision++;
        _freshFeedback = true;
        _play(
          session.answerState == KidsAnswerState.correct
              ? EngagementCue.correct
              : EngagementCue.retry,
        );
        _revealFeedback();
      }
    }
    _previousAnswer = session.answerState;
    _previousComplete = session.complete;
    _previousIndex = session.index;
  }

  @override
  void dispose() {
    session.removeListener(_sessionChanged);
    _stopAudio();
    _scroll.dispose();
    _completionFocus.dispose();
    super.dispose();
  }

  void _revealFeedback() {
    final revision = _feedbackRevision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || revision != _feedbackRevision || session.complete) return;
      final feedbackContext = _feedbackAnchor.currentContext;
      if (feedbackContext == null || !_scroll.hasClients) return;
      final fits =
          feedbackContext.size!.height <= _scroll.position.viewportDimension;
      unawaited(
        Scrollable.ensureVisible(
          feedbackContext,
          alignment: fits ? 1 : 0,
          alignmentPolicy: fits
              ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
              : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => Scaffold(
        bottomNavigationBar: session.complete
            ? LearningActionFooter(child: _completionAction(context))
            : _hasQuestionAction
            ? LearningActionFooter(child: _questionAction(context))
            : null,
        appBar: AppBar(
          backgroundColor: AppColors.purple,
          foregroundColor: Colors.white,
          toolbarHeight:
              (MediaQuery.textScalerOf(
                            context,
                          ).scale(theme.textTheme.titleLarge?.fontSize ?? 22) *
                          2.6 +
                      16)
                  .clamp(64, double.infinity),
          title: Text(
            session.activity.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          leading: IconButton(
            tooltip: 'ఆటలకు వెళ్లు / Return to activities',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          actions: [
            IconButton(
              tooltip: 'మళ్లీ మొదలుపెట్టు / Restart activity',
              onPressed: session.restart,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: _scroll,
            key: ValueKey(
              session.complete
                  ? 'kids-activity-completion-scroll'
                  : 'kids-activity-scroll',
            ),
            padding: EdgeInsets.all(session.complete ? 8 : 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: session.complete
                    ? AnswerCharacterCelebration(
                        key: const ValueKey('learning-completion-celebration'),
                        animate: _freshCompletion,
                        child: _completion(context),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            key: const ValueKey('learning-progress-panel'),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Color.alphaBlend(
                                AppColors.purple.withValues(alpha: 0.1),
                                scheme.surface,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'ప్రశ్న ${session.index + 1} / ${session.activity.questions.length}',
                                  key: const ValueKey(
                                    'learning-question-number',
                                  ),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: session.progress,
                                  color: AppColors.purple,
                                  backgroundColor: AppColors.purple.withValues(
                                    alpha: 0.15,
                                  ),
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(20),
                                  semanticsLabel: 'పూర్తయిన ప్రశ్నలు',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _question(context),
                          const SizedBox(height: 12),
                          if (session.activity.type == KidsActivityType.builder)
                            _builder(context)
                          else
                            for (final choice in session.choices) ...[
                              _choice(context, choice),
                              const SizedBox(height: 12),
                            ],
                          if (session.answerState != KidsAnswerState.ready) ...[
                            AnswerCharacterCelebration(
                              key: ValueKey(
                                'learning-celebration-$_feedbackRevision',
                              ),
                              answerIndex: session.index,
                              animate:
                                  _freshFeedback &&
                                  session.answerState ==
                                      KidsAnswerState.correct,
                              child: _feedback(context),
                            ),
                            const SizedBox(height: 16),
                          ],
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const KidsLearningText.control(
                              'ఆటలకు వెళ్లు',
                              english: 'Return to activities',
                              center: true,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _questionAction(BuildContext context) {
    final correct = session.answerState == KidsAnswerState.correct;
    final enabled = correct || session.canCheck;
    final scheme = Theme.of(context).colorScheme;
    final finalQuestion =
        session.index + 1 == session.activity.questions.length;
    return SizedBox(
      width: double.infinity,
      child: TapFeedback(
        enabled: enabled,
        child: FilledButton.icon(
          key: ValueKey(correct ? 'learning-next' : 'learning-check'),
          onPressed: correct
              ? session.next
              : session.canCheck
              ? session.check
              : null,
          icon: Icon(
            correct ? Icons.arrow_forward_rounded : Icons.check_rounded,
          ),
          iconAlignment: IconAlignment.end,
          style: FilledButton.styleFrom(
            backgroundColor: correct
                ? AppColors.purple
                : Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: scheme.surfaceContainerHighest,
            disabledForegroundColor: scheme.onSurfaceVariant,
            minimumSize: const Size(48, 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          label: KidsLearningText.control(
            correct
                ? (finalQuestion ? 'ఆట ముగించు' : 'తరువాతి ప్రశ్న')
                : 'సరిచూడు',
            english: correct
                ? (finalQuestion ? 'Finish activity' : 'Next question')
                : 'Check answer',
            center: true,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: enabled ? Colors.white : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _completionAction(BuildContext context) {
    final theme = Theme.of(context);
    return TapFeedback(
      child: FilledButton.icon(
        key: ValueKey(
          widget.onNext == null ? 'learning-return' : 'learning-next-activity',
        ),
        onPressed: _leavingCompletion
            ? null
            : () => _leaveCompletion(
                widget.onNext ?? () => Navigator.of(context).pop(),
              ),
        icon: const Icon(Icons.arrow_forward_rounded),
        iconAlignment: IconAlignment.end,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        label: KidsLearningText.control(
          widget.onNext == null ? 'ఆటలకు వెళ్లు' : 'తరువాతి స్థాయి',
          english: widget.onNext == null
              ? 'Return to activities'
              : 'Next level',
          center: true,
          style: theme.textTheme.labelLarge?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Container(
      key: const ValueKey('learning-question-panel'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          AppColors.gold.withValues(alpha: dark ? 0.08 : 0.14),
          scheme.surface,
        ),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: dark ? 0.3 : 0.6),
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KidsLearningText(
            session.question.prompt,
            english: session.question.englishPrompt,
            center: true,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (session.question.imageAsset != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 176,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 168,
                      height: 168,
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(
                          alpha: dark ? 0.16 : 0.3,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Image.asset(
                    session.question.imageAsset!,
                    height: 176,
                    fit: BoxFit.contain,
                    cacheWidth: 600,
                    semanticLabel: session.question.imageDescription,
                  ),
                ],
              ),
            ),
          ],
          if (session.question.display != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: KidsLearningText(
                session.answerState == KidsAnswerState.correct &&
                        session.question.completedWord != null
                    ? session.question.completedWord!
                    : session.question.display!,
                center: true,
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (session.activity.type == KidsActivityType.completion)
            KidsLearningText(
              session.question.explanation,
              english: session.question.englishExplanation,
              center: true,
              style: theme.textTheme.bodyLarge,
            ),
          if (session.activity.type == KidsActivityType.letter)
            PronunciationButton(text: session.question.display!),
          if (session.answerState == KidsAnswerState.correct)
            PronunciationButton(
              text: session.question.completedWord ?? session.question.answer,
            ),
        ],
      ),
    );
  }

  Widget _choice(BuildContext context, KidsChoice choice) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final selected = session.choice == choice.telugu;
    final correct = selected && session.answerState == KidsAnswerState.correct;
    final incorrect =
        selected && session.answerState == KidsAnswerState.incorrect;
    final (background, foreground) = switch ((selected, session.answerState)) {
      (true, KidsAnswerState.correct) => (
        dark ? AppColors.darkSuccessBackground : AppColors.successBackground,
        dark ? AppColors.darkSuccessForeground : AppColors.successForeground,
      ),
      (true, KidsAnswerState.incorrect) => (
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      (true, _) => (AppColors.purple, Colors.white),
      _ => (
        Color.alphaBlend(
          AppColors.purple.withValues(alpha: dark ? 0.12 : 0.04),
          scheme.surface,
        ),
        scheme.onSurface,
      ),
    };
    return Semantics(
      selected: selected,
      child: TapFeedback(
        enabled: !session.locked,
        child: OutlinedButton(
          key: ValueKey('learning-choice-${choice.telugu}'),
          onPressed: session.locked
              ? null
              : () {
                  session.selectChoice(choice.telugu);
                  if (session.activity.type == KidsActivityType.picture ||
                      session.activity.type == KidsActivityType.letter) {
                    session.check();
                  }
                },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 64),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            backgroundColor: background,
            foregroundColor: foreground,
            disabledBackgroundColor: background,
            disabledForegroundColor: foreground,
            side: BorderSide(
              color: selected
                  ? correct || incorrect
                        ? foreground
                        : AppColors.purple
                  : AppColors.purple.withValues(alpha: dark ? 0.65 : 0.3),
              width: selected ? 2 : 1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 120),
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? foreground.withValues(alpha: 0.12)
                        : AppColors.purple,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    correct
                        ? Icons.check_rounded
                        : incorrect
                        ? Icons.refresh_rounded
                        : selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.circle_outlined,
                    key: ValueKey('learning-choice-status-${choice.telugu}'),
                    color: selected ? foreground : Colors.white,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: KidsLearningText(
                  choice.telugu,
                  english: choice.english,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _builder(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const ValueKey('learning-built-word'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text(
                session.selectedTiles.isEmpty
                    ? '…'
                    : session.selectedTiles
                          .map((i) => session.question.tiles[i])
                          .join(),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final i in session.selectedTiles)
                    InputChip(
                      key: ValueKey('learning-selected-$i'),
                      label: Text(session.question.tiles[i]),
                      deleteButtonTooltipMessage:
                          'ఈ అక్షరం తీసేయి / Remove this letter',
                      onDeleted: session.locked
                          ? null
                          : () => session.removeTile(i),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < session.question.tiles.length; i++)
              TapFeedback(
                enabled: !session.locked && !session.selectedTiles.contains(i),
                child: OutlinedButton(
                  key: ValueKey('learning-tile-$i'),
                  onPressed: session.locked || session.selectedTiles.contains(i)
                      ? null
                      : () => session.selectTile(i),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 64),
                    padding: const EdgeInsets.all(12),
                  ),
                  child: Text(
                    session.question.tiles[i],
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final labelSize = MediaQuery.textScalerOf(
              context,
            ).scale(theme.textTheme.labelLarge?.fontSize ?? 14);
            final stacked =
                constraints.maxWidth < (labelSize * 7 + 32) * 2 + 12;
            final width = stacked
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final undo in [true, false])
                  SizedBox(
                    width: width,
                    child: _builderAction(context, undo: undo),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _builderAction(BuildContext context, {required bool undo}) {
    final theme = Theme.of(context);
    final enabled =
        !session.locked && (!undo || session.selectedTiles.isNotEmpty);
    final background = undo ? AppColors.gold : AppColors.purple;
    final foreground = undo ? AppColors.ink : Colors.white;
    return TapFeedback(
      enabled: enabled,
      child: FilledButton(
        key: ValueKey(undo ? 'learning-undo' : 'learning-clear'),
        onPressed: enabled
            ? undo
                  ? session.undoTile
                  : session.clearAttempt
            : null,
        style:
            FilledButton.styleFrom(
              backgroundColor: background,
              foregroundColor: foreground,
              disabledBackgroundColor:
                  theme.colorScheme.surfaceContainerHighest,
              disabledForegroundColor: theme.colorScheme.onSurfaceVariant,
              minimumSize: const Size(48, 64),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              elevation: 2,
              shadowColor: background.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              animationDuration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
            ).copyWith(
              elevation: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.disabled) ||
                        states.contains(WidgetState.pressed)
                    ? 0
                    : 2,
              ),
              overlayColor: WidgetStatePropertyAll(
                foreground.withValues(alpha: 0.06),
              ),
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? theme.colorScheme.outlineVariant
                      : undo
                      ? AppColors.deepOrange
                      : AppColors.purple,
                  width: 1.5,
                ),
              ),
            ),
        child: Row(
          children: [
            Icon(
              undo ? Icons.undo_rounded : Icons.restart_alt_rounded,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: KidsLearningText.control(
                undo ? 'చివరిది తీసేయి' : 'మళ్లీ అమర్చు',
                english: undo ? 'Undo last tile' : 'Reset attempt',
                center: true,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: enabled
                      ? foreground
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedback(BuildContext context) {
    final correct = session.answerState == KidsAnswerState.correct;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final foreground = correct
        ? dark
              ? AppColors.darkSuccessForeground
              : AppColors.successForeground
        : scheme.onErrorContainer;
    final background = correct
        ? dark
              ? AppColors.darkSuccessBackground
              : AppColors.successBackground
        : scheme.errorContainer;
    return Semantics(
      key: _feedbackAnchor,
      liveRegion: true,
      child: Container(
        key: ValueKey(correct ? 'learning-correct' : 'learning-retry'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: foreground.withValues(alpha: 0.25)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: foreground,
                    shape: BoxShape.circle,
                  ),
                  child: EngagementReaction(
                    key: ValueKey(
                      'learning-feedback-motion-$_feedbackRevision',
                    ),
                    moment: correct
                        ? EngagementMoment.correct
                        : EngagementMoment.retry,
                    animate: _freshFeedback,
                    child: Icon(
                      correct ? Icons.star_rounded : Icons.refresh_rounded,
                      size: 32,
                      color: correct ? AppColors.gold : background,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: KidsLearningText(
                    correct ? 'శభాష్! చాలా బాగా చేశావు!' : 'మళ్లీ ప్రయత్నించు!',
                    english: correct ? 'Well done!' : 'Try again!',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (correct) ...[
              const SizedBox(height: 8),
              KidsLearningText(
                session.question.explanation,
                english: session.question.englishExplanation,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: foreground),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _completion(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark
        ? Color.lerp(AppColors.purple, Colors.white, 0.5)!
        : AppColors.purple;
    final successBackground = dark
        ? AppColors.darkSuccessBackground
        : AppColors.successBackground;
    final successForeground = dark
        ? AppColors.darkSuccessForeground
        : AppColors.successForeground;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Focus(
          focusNode: _completionFocus,
          autofocus: true,
          child: Semantics(
            header: true,
            liveRegion: true,
            child: KidsLearningText(
              'ఆట పూర్తయింది!',
              key: const ValueKey('learning-completion-heading'),
              english: 'Activity completed.',
              center: true,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SpecialAchievementCelebration(
          key: const ValueKey('learning-completion-motion'),
          completed: session.complete,
          animate: _freshCompletion,
          earnedStar: session.earnedStarOnCompletion,
          totalStars: widget.learning?.stars,
        ),
        const SizedBox(height: 8),
        Container(
          key: const ValueKey('learning-completion-result'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: successBackground,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_rounded, color: successForeground, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (session.earnedStarOnCompletion)
                      KidsLearningText(
                        'ఒక నక్షత్రం సంపాదించావు!',
                        english: 'You earned one star!',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: successForeground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    KidsLearningText(
                      '${session.score} / ${session.activity.questions.length} ప్రశ్నలు పూర్తి చేశావు.',
                      english: 'All questions completed!',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: successForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        KidsLearningText(
          'ఒక్కో ఆటకు ఒక నక్షత్రం. మీ పురోగతి ఈ పరికరంలో ఉంటుంది.',
          english:
              'One saved star per activity. Replays never add duplicate stars.',
          center: true,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        _completionActions(context, accent: accent),
      ],
    );
  }

  Widget _completionActions(BuildContext context, {required Color accent}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelSize = MediaQuery.textScalerOf(
          context,
        ).scale(theme.textTheme.labelLarge?.fontSize ?? 14);
        final sideBySide =
            widget.onNext != null &&
            constraints.maxWidth >= 240 &&
            labelSize <= 20;
        final width = sideBySide
            ? (constraints.maxWidth - 8) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: width,
              child: TapFeedback(
                child: OutlinedButton(
                  key: const ValueKey('learning-restart'),
                  onPressed: _leavingCompletion ? null : session.restart,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    backgroundColor: Color.alphaBlend(
                      AppColors.purple.withValues(alpha: 0.06),
                      scheme.surface,
                    ),
                    side: BorderSide(color: accent.withValues(alpha: 0.5)),
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: KidsLearningText.control(
                    'మళ్లీ ఆడుదాం',
                    english: 'Play again',
                    center: true,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.onNext != null)
              SizedBox(
                width: width,
                child: TextButton(
                  key: const ValueKey('learning-return'),
                  onPressed: _leavingCompletion
                      ? null
                      : () =>
                            _leaveCompletion(() => Navigator.of(context).pop()),
                  child: KidsLearningText.control(
                    'ఆటలకు వెళ్లు',
                    english: 'Return to activities',
                    center: true,
                    style: theme.textTheme.labelLarge?.copyWith(color: accent),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
