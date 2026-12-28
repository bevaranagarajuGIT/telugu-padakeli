import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/culture/culture_screen.dart';
import '../../features/writing/writing_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/kids_learning_screen.dart';
import '../../screens/padakeli_screen.dart';
import '../../screens/progress_screen.dart';
import '../../screens/riddles_screen.dart';
import '../../screens/settings_screen.dart';
import '../../core/learning_progress.dart';
import '../../services/engagement_audio_manager.dart';
import '../../services/pronunciation_audio_manager.dart';
import '../../services/diagnostics.dart';
import '../../shared/widgets/bottom_navigation.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    this.writingEnabled = const bool.fromEnvironment(
      'ENABLE_AKSHARA_WRITING',
      defaultValue: true,
    ),
    this.cultureEnabled = const bool.fromEnvironment(
      'ENABLE_TELUGU_CULTURE',
      defaultValue: true,
    ),
    super.key,
  });

  final bool writingEnabled;
  final bool cultureEnabled;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  final _visited = <int>{0};
  bool _settingsOpen = false;
  bool _dailyOpen = false;
  bool _riddlesOpen = false;
  bool _cultureOpen = false;
  int _resumeRequest = 0;
  int? _classicPuzzleId;
  int _classicPuzzleRequest = 0;
  int _resetRevision = 0;
  final _tabLevels = <int, int?>{};
  final _tabScreens = <int, DiagnosticScreen>{};

  @override
  void initState() {
    super.initState();
    context.read<Diagnostics?>()?.location(DiagnosticScreen.home);
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.writingEnabled && !widget.writingEnabled) {
      _visited.remove(4);
      if (_selectedIndex == 4) _select(0);
    }
    if (!widget.cultureEnabled) _closeCulture();
  }

  Future<void> _openDaily({String? date}) async {
    if (_dailyOpen) return;
    final diagnostics = context.read<Diagnostics?>();
    final previous = diagnostics?.screen;
    final level = diagnostics?.level;
    diagnostics?.location(DiagnosticScreen.daily);
    final saved = context.read<LearningProgress?>();
    int? nextPuzzleId;
    setState(() => _dailyOpen = true);
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PadakeliScreen(
            dailyDate: date ?? saved?.today ?? calendarDay(DateTime.now()),
            onNextPuzzle: (id) {
              if (nextPuzzleId != null) return;
              nextPuzzleId = id;
              Navigator.of(context).pop();
            },
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _dailyOpen = false);
      if (previous != null) diagnostics?.location(previous, level: level);
    }
    if (mounted && nextPuzzleId != null) {
      setState(() {
        _classicPuzzleId = nextPuzzleId;
        _classicPuzzleRequest++;
      });
      _select(1);
    }
  }

  void _resume() {
    final saved = context.read<LearningProgress?>();
    switch (saved?.lastDestination) {
      case 'riddles':
        _openRiddles(resume: true);
      case 'kids' || 'practice':
        setState(() => _resumeRequest++);
        _select(2);
      case 'daily':
        _openDaily(date: saved?.lastDailyDate);
      default:
        _select(1);
    }
  }

  Future<void> _openRiddles({bool resume = false}) async {
    if (_riddlesOpen) return;
    final diagnostics = context.read<Diagnostics?>();
    final previous = diagnostics?.screen;
    final level = diagnostics?.level;
    diagnostics?.location(DiagnosticScreen.riddles);
    context.read<EngagementAudioManager?>()?.stop();
    context.read<PronunciationAudioManager?>()?.stop();
    setState(() => _riddlesOpen = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => RiddlesScreen(resume: resume)),
      );
    } finally {
      if (mounted) setState(() => _riddlesOpen = false);
      if (previous != null) diagnostics?.location(previous, level: level);
    }
  }

  Future<void> _openSettings() async {
    if (_settingsOpen) return;
    setState(() => _settingsOpen = true);
    try {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
    } finally {
      if (mounted) setState(() => _settingsOpen = false);
    }
  }

  // Culture is shown inside the Home tab so the bottom tabs stay available.
  void _openCulture() {
    if (!widget.cultureEnabled || _cultureOpen) return;
    context.read<Diagnostics?>()?.location(DiagnosticScreen.culture);
    context.read<EngagementAudioManager?>()?.stop();
    context.read<PronunciationAudioManager?>()?.stop();
    setState(() => _cultureOpen = true);
  }

  void _closeCulture() {
    if (!_cultureOpen) return;
    context.read<Diagnostics?>()?.location(DiagnosticScreen.home);
    setState(() => _cultureOpen = false);
  }

  void _select(int index) {
    if (_cultureOpen) _closeCulture();
    final diagnostics = context.read<Diagnostics?>();
    if (_selectedIndex != index) {
      _tabLevels[_selectedIndex] = diagnostics?.level;
      if (diagnostics != null) {
        _tabScreens[_selectedIndex] = diagnostics.screen;
        diagnostics.location(
          _tabScreens[index] ??
              [
                DiagnosticScreen.home,
                DiagnosticScreen.classic,
                DiagnosticScreen.kids,
                DiagnosticScreen.progress,
                DiagnosticScreen.writing,
              ][index],
          level: _tabLevels[index],
        );
      }
      context.read<EngagementAudioManager?>()?.stop();
      context.read<PronunciationAudioManager?>()?.stop();
      FocusScope.of(context).unfocus();
    }
    setState(() {
      _selectedIndex = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<LearningProgress?>();
    if (saved != null && saved.resetRevision != _resetRevision) {
      _resetRevision = saved.resetRevision;
      _selectedIndex = 0;
      _cultureOpen = false;
      _classicPuzzleId = null;
      _classicPuzzleRequest = 0;
      _visited
        ..clear()
        ..add(0);
    }
    return PopScope<Object?>(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0 && _selectedIndex != 4) _select(0);
      },
      child: Scaffold(
        body: IndexedStack(
          key: ValueKey(_resetRevision),
          index: _selectedIndex,
          children: [
            Stack(
              children: [
                Offstage(
                  offstage: _cultureOpen,
                  child: TickerMode(
                    enabled:
                        _selectedIndex == 0 &&
                        !_settingsOpen &&
                        !_dailyOpen &&
                        !_riddlesOpen &&
                        !_cultureOpen,
                    child: HomeScreen(
                      hasActivePuzzle: saved?.hasClassic ?? false,
                      hasSavedLearning: saved?.lastDestination != null,
                      storageNotice:
                          saved?.storageError ?? saved?.recoveryNotice,
                      onClassic: () => _select(1),
                      onLearn: () => _select(2),
                      onProgress: () => _select(3),
                      onSettings: _openSettings,
                      onDaily: _openDaily,
                      onRiddles: _openRiddles,
                      onResume: _resume,
                      onWriting: widget.writingEnabled
                          ? () => _select(4)
                          : null,
                      onCulture: widget.cultureEnabled ? _openCulture : null,
                    ),
                  ),
                ),
                if (_cultureOpen)
                  TickerMode(
                    enabled:
                        _selectedIndex == 0 &&
                        !_settingsOpen &&
                        !_dailyOpen &&
                        !_riddlesOpen,
                    child: CultureScreen(onClose: _closeCulture),
                  ),
              ],
            ),
            _visited.contains(1)
                ? TickerMode(
                    enabled:
                        _selectedIndex == 1 &&
                        !_settingsOpen &&
                        !_dailyOpen &&
                        !_riddlesOpen,
                    child: PadakeliScreen(
                      onBack: () => _select(0),
                      initialPuzzleId: _classicPuzzleId,
                      puzzleRequest: _classicPuzzleRequest,
                    ),
                  )
                : const SizedBox.shrink(),
            _visited.contains(2)
                ? TickerMode(
                    enabled:
                        _selectedIndex == 2 &&
                        !_settingsOpen &&
                        !_dailyOpen &&
                        !_riddlesOpen,
                    child: KidsLearningScreen(
                      onBack: () => _select(0),
                      resumeRequest: _resumeRequest,
                    ),
                  )
                : const SizedBox.shrink(),
            _visited.contains(3)
                ? TickerMode(
                    enabled:
                        _selectedIndex == 3 &&
                        !_settingsOpen &&
                        !_dailyOpen &&
                        !_riddlesOpen,
                    child: ProgressScreen(
                      onResume: _resume,
                      onLearn: () => _select(2),
                      onRiddles: _openRiddles,
                    ),
                  )
                : const SizedBox.shrink(),
            widget.writingEnabled && _visited.contains(4)
                ? TickerMode(
                    enabled:
                        _selectedIndex == 4 &&
                        !_settingsOpen &&
                        !_dailyOpen &&
                        !_riddlesOpen,
                    child: WritingScreen(
                      onBack: () => _select(0),
                      active:
                          _selectedIndex == 4 &&
                          !_settingsOpen &&
                          !_dailyOpen &&
                          !_riddlesOpen,
                    ),
                  )
                : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: BottomNavigation(
          selectedIndex: _selectedIndex,
          onSelected: _select,
          writingEnabled: widget.writingEnabled,
        ),
      ),
    );
  }
}
