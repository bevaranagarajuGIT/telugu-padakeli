import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/theme/app_colors.dart';
import '../core/app_settings_controller.dart';
import '../core/kids_learning_controller.dart';
import '../models/kids_learning.dart';
import '../services/engagement_audio_manager.dart';
import '../services/pronunciation_audio_manager.dart';
import '../shared/widgets/home_artwork.dart';
import '../widgets/engagement_motion.dart';
import '../widgets/kids_learning_text.dart';
import '../widgets/learning_action_footer.dart';
import '../widgets/pronunciation_button.dart';

class KidsActivityScreen extends StatefulWidget {
  const KidsActivityScreen({
    required this.session,
    this.learning,
    this.onNext,
    this.trail,
    super.key,
  });
  final KidsActivitySession session;
  final KidsLearningController? learning;
  final VoidCallback? onNext;

  /// The current age path, used to show the finished round on the trail.
  final List<KidsLearningActivity>? trail;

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
    final englishHelper = context.select<AppSettingsController, bool>(
      (settings) => settings.englishHelper,
    );
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => Scaffold(
        bottomNavigationBar: !session.complete && _hasQuestionAction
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
            tooltip: KidsLearningText.label(
              context,
              'ఆటలకు వెళ్లు',
              'Return to activities',
            ),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          actions: [
            IconButton(
              key: const ValueKey('learning-english-helper'),
              // Kept bilingual in both states so a non-Telugu reader can
              // always find the switch that turns English back on.
              tooltip: englishHelper
                  ? 'ఇంగ్లీష్ సహాయం దాచు / Hide English help'
                  : 'ఇంగ్లీష్ సహాయం చూపు / Show English help',
              isSelected: englishHelper,
              style: IconButton.styleFrom(
                backgroundColor: englishHelper
                    ? Colors.white.withValues(alpha: 0.22)
                    : null,
              ),
              onPressed: () => context
                  .read<AppSettingsController>()
                  .setEnglishHelper(!englishHelper),
              icon: const Icon(Icons.translate_rounded),
            ),
            if (!session.complete)
              IconButton(
                tooltip: KidsLearningText.label(
                  context,
                  'మళ్లీ మొదలుపెట్టు',
                  'Restart activity',
                ),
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
            padding: session.complete
                ? const EdgeInsets.fromLTRB(20, 24, 20, 28)
                : const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: session.complete
                    ? AnswerCharacterCelebration(
                        key: const ValueKey('learning-completion-celebration'),
                        animate: _freshCompletion,
                        englishFollowsHelper: true,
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
                              englishFollowsHelper: true,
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
                              followsHelper: true,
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
            followsHelper: true,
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

  // Same palette as the trail's Play button; the solid lower edge makes it a
  // pressable game button.
  Widget _completionAction(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final face = dark ? AppColors.gold : AppColors.deepBlue;
    final edge = dark ? const Color(0xFFB58A00) : const Color(0xFF06338A);
    final ink = dark ? AppColors.ink : Colors.white;
    final advance = widget.onNext != null;
    return TapFeedback(
      enabled: !_leavingCompletion,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: edge, offset: const Offset(0, 6)),
            BoxShadow(
              color: face.withValues(alpha: 0.25),
              offset: const Offset(0, 10),
              blurRadius: 18,
            ),
          ],
        ),
        child: FilledButton(
          key: ValueKey(advance ? 'learning-next-activity' : 'learning-return'),
          onPressed: _leavingCompletion
              ? null
              : () => _leaveCompletion(
                  widget.onNext ?? () => Navigator.of(context).pop(),
                ),
          style: FilledButton.styleFrom(
            backgroundColor: face,
            foregroundColor: ink,
            elevation: 0,
            minimumSize: const Size(48, 64),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: KidsLearningText.control(
                  followsHelper: true,
                  advance ? 'తరువాతి ఆట' : 'ఆటల దారికి వెళ్లు',
                  english: advance ? 'Next activity' : 'Back to trail',
                  center: true,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: dark ? AppColors.deepBlue : AppColors.gold,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 36,
                  child: Icon(
                    advance ? Icons.play_arrow_rounded : Icons.map_rounded,
                    color: dark ? Colors.white : AppColors.navy,
                  ),
                ),
              ),
            ],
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
                      deleteButtonTooltipMessage: KidsLearningText.label(
                        context,
                        'ఈ అక్షరం తీసేయి',
                        'Remove this letter',
                      ),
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
                followsHelper: true,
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
    final dark = theme.brightness == Brightness.dark;
    final questionCount = session.activity.questions.length;
    final totalStars = widget.learning?.stars;
    final earnedStar = _freshCompletion && session.earnedStarOnCompletion;
    final trail = widget.trail;
    final trailIndex =
        trail?.indexWhere((item) => item.id == session.activity.id) ?? -1;
    final telugu = [
      'శభాష్! ఆట పూర్తయింది. ${session.score} / $questionCount ప్రశ్నలు.',
      if (earnedStar) 'ఒక నక్షత్రం సంపాదించావు!',
      if (totalStars != null) 'మొత్తం నక్షత్రాలు: $totalStars.',
    ].join(' ');
    final english = [
      'Well done! Activity completed. ${session.score} of $questionCount.',
      if (earnedStar) 'You earned one star!',
      if (totalStars != null)
        totalStars == 1 ? '1 star collected.' : '$totalStars stars collected.',
    ].join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Focus(
          focusNode: _completionFocus,
          autofocus: true,
          child: Semantics(
            header: true,
            liveRegion: true,
            label: KidsLearningText.label(context, telugu, english),
            excludeSemantics: true,
            child: KidsLearningText(
              'శభాష్!',
              key: const ValueKey('learning-completion-heading'),
              english: 'Well done!',
              center: true,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: dark ? AppColors.gold : AppColors.purple,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _StarReward(total: totalStars, celebrate: earnedStar),
        if (trail != null && trailIndex >= 0) ...[
          const SizedBox(height: 20),
          _TrailHop(
            path: trail,
            index: trailIndex,
            completed: (id) =>
                widget.learning?.completed(id) ?? id == session.activity.id,
            animate: _freshCompletion,
          ),
        ],
        const SizedBox(height: 28),
        _completionAction(context),
        const SizedBox(height: 20),
        _completionActions(context),
      ],
    );
  }

  Widget _completionActions(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 32,
    runSpacing: 12,
    children: [
      _RoundAction(
        key: const ValueKey('learning-restart'),
        icon: Icons.replay_rounded,
        color: const Color(0xFFFFE2C4),
        darkColor: const Color(0xFF5A3A1E),
        label: 'మళ్లీ',
        english: 'Play again',
        onPressed: _leavingCompletion ? null : session.restart,
      ),
      if (widget.onNext != null)
        _RoundAction(
          key: const ValueKey('learning-return'),
          icon: Icons.map_rounded,
          color: const Color(0xFFD4F5E3),
          darkColor: const Color(0xFF1E4A38),
          label: 'దారి',
          english: 'Back to trail',
          onPressed: _leavingCompletion
              ? null
              : () => _leaveCompletion(() => Navigator.of(context).pop()),
        ),
    ],
  );
}

class _StarReward extends StatelessWidget {
  const _StarReward({required this.total, required this.celebrate});
  final int? total;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return ExcludeSemantics(
      child: EngagementTimeline(
        duration: const Duration(milliseconds: 700),
        animate: celebrate,
        builder: (context, motion) => AnimatedBuilder(
          animation: motion,
          builder: (context, child) => Transform.scale(
            scale: celebrate ? Curves.elasticOut.transform(motion.value) : 1,
            child: child,
          ),
          child: Row(
            key: const ValueKey('learning-completion-result'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.star_rounded,
                key: celebrate ? const ValueKey('learning-earned-star') : null,
                color: AppColors.gold,
                size: 64,
                shadows: const [
                  Shadow(
                    color: Color(0x66B58A00),
                    offset: Offset(0, 3),
                    blurRadius: 4,
                  ),
                ],
              ),
              if (total != null) ...[
                const SizedBox(width: 8),
                Text(
                  '$total',
                  key: const ValueKey('learning-star-total'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: dark ? Colors.white : AppColors.navy,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A short window of the age path: the parrot hops from the finished round
/// to the next one, and finished rounds show a gold star.
class _TrailHop extends StatelessWidget {
  const _TrailHop({
    required this.path,
    required this.index,
    required this.completed,
    required this.animate,
  });

  final List<KidsLearningActivity> path;
  final int index;
  final bool Function(String id) completed;
  final bool animate;

  static const _stop = 48.0;
  static const _stopTop = 68.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final count = math.min(4, path.length);
    final start = (index - 1).clamp(0, path.length - count);
    final next = index + 1 < path.length ? path[index + 1] : null;
    final target = next == null ? index : index + 1;
    return Container(
      key: const ValueKey('learning-completion-trail'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF193A56), Color(0xFF174A46)]
              : const [Color(0xFFD8F5FF), Color(0xFFCFF2E0)],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              height: _stopTop + _stop + 4,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final span = constraints.maxWidth - _stop;
                  double x(int i) =>
                      count == 1 ? span / 2 : span * (i - start) / (count - 1);
                  return EngagementTimeline(
                    duration: const Duration(milliseconds: 1100),
                    animate: animate,
                    builder: (context, motion) => AnimatedBuilder(
                      animation: motion,
                      builder: (context, _) {
                        final t = Curves.easeInOutCubic.transform(
                          ((motion.value - 0.3) / 0.7).clamp(0.0, 1.0),
                        );
                        final parrotX = x(index) + (x(target) - x(index)) * t;
                        final lift = math.sin(math.pi * t) * 28;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: _stop / 2,
                              right: _stop / 2,
                              top: _stopTop + _stop / 2 - 6,
                              height: 12,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: dark
                                      ? const Color(0xFFBD985D)
                                      : const Color(0xFFFFE4A3),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                            for (var i = start; i < start + count; i++)
                              Positioned(
                                left: x(i),
                                top: _stopTop,
                                width: _stop,
                                height: _stop,
                                child: _TrailStop(
                                  key: ValueKey('learning-trail-stop-$i'),
                                  round: i + 1,
                                  done: completed(path[i].id),
                                  target: next != null && i == target,
                                ),
                              ),
                            Positioned(
                              key: const ValueKey('learning-trail-parrot'),
                              left: parrotX + _stop / 2 - 32,
                              top: _stopTop - 62 - lift,
                              width: 64,
                              height: 64,
                              child: Image.asset(
                                HomeArtwork.welcome,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.flutter_dash,
                                  size: 48,
                                  color: dark ? Colors.white : AppColors.navy,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 6),
          KidsLearningText(
            next == null
                ? 'దారి మొత్తం పూర్తయింది!'
                : 'తరువాతి మజిలీ: ${next.title}',
            english: next == null
                ? 'You finished the trail!'
                : 'Next stop: ${next.englishTitle}',
            center: true,
            style: theme.textTheme.titleSmall?.copyWith(
              color: dark ? Colors.white : AppColors.deepBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailStop extends StatelessWidget {
  const _TrailStop({
    required this.round,
    required this.done,
    required this.target,
    super.key,
  });

  final int round;
  final bool done;
  final bool target;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: done
          ? AppColors.gold
          : target
          ? Colors.white
          : const Color(0xFFE7EEF8),
      shape: BoxShape.circle,
      border: Border.all(
        color: target ? AppColors.deepBlue : Colors.white,
        width: 4,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x22000000),
          offset: Offset(0, 3),
          blurRadius: 4,
        ),
      ],
    ),
    child: Center(
      child: done
          ? const Icon(Icons.star_rounded, color: Color(0xFF936000), size: 26)
          : FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text(
                  '$round',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: target
                        ? AppColors.deepBlue
                        : const Color(0xFF6B7A90),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
    ),
  );
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.color,
    required this.darkColor,
    required this.label,
    required this.english,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final Color color;
  final Color darkColor;
  final String label;
  final String english;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? Colors.white : AppColors.navy;
    return TapFeedback(
      enabled: onPressed != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 96, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: dark ? darkColor : color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.navy.withValues(alpha: 0.18),
                          offset: const Offset(0, 4),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: SizedBox.square(
                      dimension: 60,
                      child: Icon(icon, color: ink, size: 30),
                    ),
                  ),
                  const SizedBox(height: 6),
                  KidsLearningText.control(
                    followsHelper: true,
                    label,
                    english: english,
                    center: true,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
