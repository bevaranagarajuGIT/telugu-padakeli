import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/diagnostics.dart';

import '../app/theme/app_colors.dart';
import '../core/kids_learning_controller.dart';
import '../core/learning_progress.dart';
import '../models/kids_learning.dart';
import '../services/kids_learning_service.dart';
import '../services/engagement_audio_manager.dart';
import '../shared/widgets/activity_selection.dart';
import '../shared/widgets/home_artwork.dart';
import '../widgets/kids_learning_text.dart';
import 'kids_activity_screen.dart';
import 'kids_game_screen.dart';
import 'settings_screen.dart';

class KidsLearningScreen extends StatefulWidget {
  const KidsLearningScreen({
    required this.onBack,
    this.resumeRequest = 0,
    super.key,
  });
  final VoidCallback onBack;
  final int resumeRequest;

  @override
  State<KidsLearningScreen> createState() => _KidsLearningScreenState();
}

class _KidsLearningScreenState extends State<KidsLearningScreen> {
  late final KidsLearningController _learning;
  List<KidsLearningActivity>? _activities;
  String? _error;
  bool _legacyOpen = false;
  bool _legacyVisited = false;

  @override
  void initState() {
    super.initState();
    _learning = KidsLearningController(
      storage: context.read<LearningProgress?>(),
    );
    _load();
    if (widget.resumeRequest > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
    }
  }

  @override
  void didUpdateWidget(KidsLearningScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resumeRequest != oldWidget.resumeRequest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
    }
  }

  void _resume() {
    if (!mounted) return;
    final saved = context.read<LearningProgress?>();
    if (saved?.lastDestination == 'practice') {
      _showLegacy(true);
    } else {
      final activity = _activities
          ?.where((item) => item.id == saved?.lastActivity)
          .firstOrNull;
      if (activity != null) {
        _learning.selectCategory(activity.categories.first);
        _open(activity);
      }
    }
  }

  void _load() {
    try {
      _activities = const KidsLearningService().getActivities();
      _error = null;
    } on FormatException catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'Kids learning content',
        ),
      );
      _error = 'ఆటల సమాచారం తెరవలేకపోయాం. మళ్లీ ప్రయత్నించండి.';
    }
  }

  @override
  void dispose() {
    _learning.dispose();
    super.dispose();
  }

  Future<void> _open(KidsLearningActivity initial) async {
    var activity = initial;
    while (mounted) {
      final path = _activities!
          .where((item) => item.categories.contains(_learning.category))
          .toList();
      final index = path.indexWhere((item) => item.id == activity.id);
      final next = index >= 0 && index + 1 < path.length
          ? path[index + 1]
          : null;
      final session = _learning.sessionFor(activity);
      context.read<Diagnostics?>()?.location(DiagnosticScreen.kids);
      final advance = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (routeContext) => KidsActivityScreen(
            session: session,
            learning: _learning,
            trail: path,
            onNext: next == null
                ? null
                : () => Navigator.of(routeContext).pop(true),
          ),
        ),
      );
      if (!mounted || advance != true || !session.complete || next == null) {
        break;
      }
      activity = next;
    }
    if (mounted) {
      context.read<Diagnostics?>()?.location(DiagnosticScreen.kids);
      setState(() {});
    }
  }

  void _showLegacy(bool open) {
    context.read<Diagnostics?>()?.location(
      open ? DiagnosticScreen.practice : DiagnosticScreen.kids,
    );
    context.read<EngagementAudioManager?>()?.stop();
    setState(() {
      if (open) _legacyVisited = true;
      _legacyOpen = open;
    });
  }

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: _legacyOpen ? 1 : 0,
    children: [
      TickerMode(enabled: !_legacyOpen, child: _dashboard(context)),
      _legacyVisited
          ? TickerMode(
              enabled: _legacyOpen,
              child: KidsGameScreen(onBack: () => _showLegacy(false)),
            )
          : const SizedBox.shrink(),
    ],
  );

  Widget _dashboard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListenableBuilder(
      listenable: _learning,
      builder: (context, _) => Scaffold(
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
          title: const Text(
            'పిల్లల ఆటలు',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          leading: IconButton(
            tooltip: KidsLearningText.label(
              context,
              'హోమ్‌కు వెళ్లు',
              'Back to Home',
            ),
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          actions: [
            IconButton(
              tooltip: KidsLearningText.label(
                context,
                'సెట్టింగ్స్',
                'Settings',
              ),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const ValueKey('kids-dashboard-scroll'),
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _agePaths(),
                    const SizedBox(height: 12),
                    if (_error != null) ...[
                      Text(_error!),
                      TextButton(
                        onPressed: () => setState(_load),
                        child: const KidsLearningText.control(
                          followsHelper: true,
                          'మళ్లీ ప్రయత్నించు',
                          english: 'Try again',
                          center: true,
                        ),
                      ),
                    ] else
                      ..._trail(context, scheme),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey('kids-legacy'),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: const KidsLearningText.control(
                        followsHelper: true,
                        'మునుపటి అక్షరాభ్యాసం',
                        english: 'Original seven-level practice',
                      ),
                      onPressed: () => _showLegacy(true),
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

  Widget _agePaths() {
    const gap = 8.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final minBadgeWidth = MediaQuery.textScalerOf(context).scale(14) * 6;
        final stacked = constraints.maxWidth < minBadgeWidth * 3 + gap * 2;
        final badges = [
          for (final category in LearningCategory.values)
            _AgePathBadge(
              category: category,
              selected: _learning.category == category,
              stacked: stacked,
              onTap: () => _learning.selectCategory(category),
            ),
        ];
        if (stacked) {
          return Column(
            spacing: gap,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: badges,
          );
        }
        return IntrinsicHeight(
          child: Row(
            spacing: gap,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final badge in badges) Expanded(child: badge)],
          ),
        );
      },
    );
  }

  List<Widget> _trail(BuildContext context, ColorScheme scheme) {
    final path = _activities!
        .where((activity) => activity.categories.contains(_learning.category))
        .toList();
    if (path.isEmpty) return const [];
    final firstIncomplete = path.indexWhere(
      (activity) => !_learning.completed(activity.id),
    );
    final featured = firstIncomplete == -1 ? path.length - 1 : firstIncomplete;
    final activity = path[featured];
    final session = _learning.sessionFor(activity);
    final returning = featured > 0 || _learning.completed(activity.id);
    final replay = session.complete;
    final resume = !replay && (session.score > 0 || session.index > 0);
    final action = replay
        ? 'మళ్లీ ఆడుదాం'
        : resume
        ? 'కొనసాగించండి'
        : 'ఆడుదాం';
    final englishAction = replay
        ? 'Play again'
        : resume
        ? 'Resume'
        : 'Play';
    void openActivity() => _open(activity);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final skyInk = dark ? const Color(0xFFEBF6FF) : AppColors.navy;
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          painter: _TrailLandscape(dark: dark),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  key: const ValueKey('kids-welcome-panel'),
                  children: [
                    Image.asset(
                      HomeArtwork.welcome,
                      width: 96,
                      height: 98,
                      excludeFromSemantics: true,
                      cacheWidth: 288,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          KidsLearningText(
                            returning ? 'భలే! ఇంకో మెట్టు!' : 'నాతో ఆడతావా?',
                            english: returning
                                ? 'One step higher!'
                                : 'Come play with me!',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: skyInk,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Semantics(
                            label: KidsLearningText.label(
                              context,
                              'మొత్తం ${_learning.stars} నక్షత్రాలు',
                              '${_learning.stars} stars',
                            ),
                            excludeSemantics: true,
                            child: Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 24,
                                  color: dark
                                      ? AppColors.gold
                                      : const Color(0xFF936000),
                                ),
                                Text(
                                  '${_learning.stars}',
                                  key: const ValueKey('kids-stars'),
                                  style: TextStyle(
                                    color: skyInk,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  key: const ValueKey('kids-trail-featured'),
                  margin: EdgeInsets.zero,
                  color: dark
                      ? scheme.surfaceContainerHigh
                      : const Color(0xFFFFFAE8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: dark ? scheme.outline : const Color(0xFFFFCB56),
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            _roundArtwork(context, activity),
                            const SizedBox(width: 10),
                            Expanded(
                              child: KidsLearningText.control(
                                followsHelper: true,
                                activity.title,
                                english: activity.englishTitle,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Semantics(
                          key: ValueKey('kids-activity-${activity.id}'),
                          button: true,
                          excludeSemantics: true,
                          onTap: openActivity,
                          label:
                              '${KidsLearningText.label(context, '$action: ${activity.title}', '$englishAction: ${activity.englishTitle}')}. '
                              '${session.score} / ${activity.questions.length} ప్రశ్నలు',
                          child: FilledButton(
                            onPressed: openActivity,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.deepBlue,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(48, 56),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  replay
                                      ? Icons.replay_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: KidsLearningText.control(
                                    followsHelper: true,
                                    action,
                                    english: englishAction,
                                    center: true,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: KidsLearningText.control(
                    followsHelper: true,
                    'ఆటల దారి',
                    english: 'Adventure trail',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: skyInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Column(
                  key: const ValueKey('kids-trail-stops'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, item) in path.indexed)
                      _trailStop(
                        context,
                        item,
                        index + 1,
                        featured: index == featured,
                        last: index == path.length - 1,
                        ink: skyInk,
                        dark: dark,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _trailStop(
    BuildContext context,
    KidsLearningActivity activity,
    int round, {
    required bool featured,
    required bool last,
    required Color ink,
    required bool dark,
  }) {
    final completed = _learning.completed(activity.id);
    final session = _learning.sessionFor(activity);
    final completedText = KidsLearningText.label(
      context,
      'పూర్తయింది',
      'Completed',
    );
    final subtitle = completed
        ? completedText
        : '${session.score} / ${activity.questions.length} ప్రశ్నలు';
    final label =
        '${KidsLearningText.label(context, 'రౌండ్ $round: ${activity.title}', 'Round $round: ${activity.englishTitle}')}'
        ' · $subtitle';
    void open() => _open(activity);
    final active = featured && !completed;
    return Semantics(
      label: label,
      selected: featured,
      button: true,
      onTap: open,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: CustomPaint(
          painter: _TrailRibbon(round: round, last: last, dark: dark),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: ValueKey(
                featured
                    ? 'kids-trail-stop-${activity.id}'
                    : 'kids-activity-${activity.id}',
              ),
              borderRadius: BorderRadius.circular(14),
              onTap: open,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: _TrailRibbon.width,
                      child: Align(
                        alignment: Alignment(round.isOdd ? -.55 : .55, 0),
                        child: Material(
                          color: completed
                              ? AppColors.gold
                              : active
                              ? AppColors.deepBlue
                              : const Color(0xFFFFF4D5),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: active
                                  ? const Color(0xFFB2DCFF)
                                  : Colors.white,
                              width: 3,
                            ),
                          ),
                          elevation: dark ? 0 : 3,
                          child: SizedBox.square(
                            dimension: _TrailRibbon.marker,
                            child: Center(
                              child: completed
                                  ? const Icon(
                                      Icons.star_rounded,
                                      color: AppColors.navy,
                                      size: 30,
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '$round',
                                        style: TextStyle(
                                          color: active
                                              ? Colors.white
                                              : AppColors.navy,
                                          fontSize: 23,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          KidsLearningText.control(
                            followsHelper: true,
                            activity.title,
                            english: activity.englishTitle,
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (completed)
                            KidsLearningText.control(
                              followsHelper: true,
                              'మళ్లీ ఆడుదాం',
                              english: 'Play again',
                              style: Theme.of(
                                context,
                              ).textTheme.labelMedium?.copyWith(color: ink),
                            )
                          else if (session.score > 0)
                            KidsLearningText(
                              subtitle,
                              style: Theme.of(
                                context,
                              ).textTheme.labelMedium?.copyWith(color: ink),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _roundArtwork(context, activity),
                    const SizedBox(width: 6),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roundArtwork(BuildContext context, KidsLearningActivity activity) {
    if (activity.type == KidsActivityType.letter) {
      return ExcludeSemantics(
        child: Container(
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('అ', style: Theme.of(context).textTheme.headlineSmall),
          ),
        ),
      );
    }
    return Image.asset(
      _activityArtwork(activity.type),
      width: 54,
      height: 54,
      excludeFromSemantics: true,
      cacheWidth: 162,
    );
  }

  String _activityArtwork(KidsActivityType type) => switch (type) {
    KidsActivityType.picture || KidsActivityType.letter => HomeArtwork.learn,
    KidsActivityType.completion ||
    KidsActivityType.builder => HomeArtwork.classic,
    KidsActivityType.meaning => HomeArtwork.progress,
  };
}

class _AgePathBadge extends StatelessWidget {
  const _AgePathBadge({
    required this.category,
    required this.selected,
    required this.stacked,
    required this.onTap,
  });

  final LearningCategory category;
  final bool selected;
  final bool stacked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? Colors.white : AppColors.ink;
    final (icon, top, bottom) = switch (category) {
      LearningCategory.early => (
        Icons.eco_rounded,
        const Color(0xFFB7F59E),
        const Color(0xFF64D776),
      ),
      LearningCategory.explorers => (
        Icons.explore_rounded,
        const Color(0xFFACE6FF),
        const Color(0xFF68C6FF),
      ),
      LearningCategory.champions => (
        Icons.flag_rounded,
        const Color(0xFFDCC5FF),
        const Color(0xFFB08AF4),
      ),
    };
    final emblem = SizedBox(
      width: 44,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white.withValues(alpha: dark ? .14 : .78),
            foregroundColor: ink,
            child: Icon(icon, size: 23),
          ),
          if (selected)
            Positioned(
              right: 0,
              bottom: 0,
              child: CircleAvatar(
                radius: 8,
                backgroundColor: dark ? AppColors.gold : AppColors.deepBlue,
                foregroundColor: dark ? AppColors.ink : Colors.white,
                child: const Icon(Icons.check_rounded, size: 12),
              ),
            ),
        ],
      ),
    );
    final copy = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        KidsLearningText.control(
          followsHelper: true,
          category.title,
          english: category.english,
          center: !stacked,
          style: theme.textTheme.labelLarge?.copyWith(
            color: ink,
            fontWeight: FontWeight.w800,
          ),
          englishStyle: theme.textTheme.labelSmall?.copyWith(color: ink),
        ),
        const SizedBox(height: 3),
        Text(
          category.ages,
          style: theme.textTheme.labelMedium?.copyWith(
            color: ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
    return Semantics(
      key: ValueKey('kids-category-${category.name}'),
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label:
          '${KidsLearningText.label(context, category.title, category.english)}, '
          '${KidsLearningText.label(context, 'వయస్సు ${category.ages}', 'ages ${category.ages}')}',
      onTap: onTap,
      child: ExcludeSemantics(
        child: ActivitySelectionCard(
          top: top,
          bottom: bottom,
          selected: selected,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: stacked
                ? Row(
                    children: [
                      emblem,
                      const SizedBox(width: 10),
                      Expanded(child: copy),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [emblem, const SizedBox(height: 3), copy],
                  ),
          ),
        ),
      ),
    );
  }
}

class _TrailLandscape extends CustomPainter {
  const _TrailLandscape({required this.dark});
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = dark ? const Color(0xFF193A56) : const Color(0xFFD8F5FF),
    );
    final hills = dark
        ? const [Color(0xFF235861), Color(0xFF206454), Color(0xFF174A46)]
        : const [Color(0xFFA7E8D0), Color(0xFF76D3A7), Color(0xFF50B78B)];
    for (final (index, color) in hills.indexed) {
      final y = h * (.31 + index * .16);
      canvas.drawPath(
        Path()
          ..moveTo(0, y + 18)
          ..cubicTo(w * .35, y - 56, w * .56, y + 48, w, y - 14)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_TrailLandscape oldDelegate) => oldDelegate.dark != dark;
}

class _TrailRibbon extends CustomPainter {
  const _TrailRibbon({
    required this.round,
    required this.last,
    required this.dark,
  });
  static const width = 84.0;
  static const marker = 54.0;
  final int round;
  final bool last;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    const middle = width / 2;
    final x = middle + (width - marker) / 2 * (round.isOdd ? -.55 : .55);
    final y = size.height / 2;
    final path = Path();
    if (round == 1) {
      path.moveTo(x, y);
    } else {
      path
        ..moveTo(middle, 0)
        ..cubicTo(middle, y / 2, x, y / 2, x, y);
    }
    if (!last) {
      path.cubicTo(x, y * 1.5, middle, y * 1.5, middle, size.height);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = dark ? const Color(0xFFBD985D) : const Color(0xFFFFE4A3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 25
        ..strokeCap = StrokeCap.butt,
    );
    final dots = Paint()
      ..color = dark ? AppColors.navy : const Color(0xFF9A6634);
    for (final metric in path.computeMetrics()) {
      for (var distance = 0.0; distance < metric.length; distance += 12) {
        final point = metric.getTangentForOffset(distance);
        if (point != null) canvas.drawCircle(point.position, 2, dots);
      }
    }
  }

  @override
  bool shouldRepaint(_TrailRibbon oldDelegate) =>
      oldDelegate.round != round ||
      oldDelegate.last != last ||
      oldDelegate.dark != dark;
}
