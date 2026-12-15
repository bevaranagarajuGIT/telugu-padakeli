import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/eraser_icon.dart';
import '../../widgets/premium_telugu_text.dart';
import 'writing_canvas.dart';
import 'writing_browser.dart';
import 'writing_letters.dart';
import 'writing_header.dart';
import 'writing_session.dart';

const _inks = [
  (name: 'Blue pencil', telugu: 'నీలం పెన్సిల్', color: AppColors.actionBlue),
  (name: 'Purple pencil', telugu: 'ఊదా పెన్సిల్', color: AppColors.purple),
  (
    name: 'Coral pencil',
    telugu: 'పగడపు రంగు పెన్సిల్',
    color: Color(0xFFC44A22),
  ),
  (name: 'Green pencil', telugu: 'ఆకుపచ్చ పెన్సిల్', color: Color(0xFF007D65)),
];

enum _ComparisonAction { next, anotherSet }

class WritingScreen extends StatefulWidget {
  const WritingScreen({this.onBack, this.active = true, super.key});

  final VoidCallback? onBack;
  final bool active;

  @override
  State<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<WritingScreen> {
  final _sessions = <String, WritingSession>{};
  int _selected = 0;
  WritingCollection? _collection;
  WritingCollection? _browserStart;
  bool _choosing = true;
  bool _showReference = true;
  bool _comparisonOpen = false;
  WritingLanguage _language = WritingLanguage.english;

  void _changeLanguage(WritingLanguage language) {
    if (_language == language) return;
    setState(() => _language = language);
  }

  WritingLetter get _letter => _collection!.letters[_selected];
  WritingSession get _session =>
      _sessions.putIfAbsent(_letter.id, WritingSession.new);

  @override
  void dispose() {
    for (final session in _sessions.values) {
      session.dispose();
    }
    super.dispose();
  }

  Future<void> _showHelp() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        _language.label('రాత సాధన గురించి', 'Writing practice preview'),
      ),
      content: SingleChildScrollView(
        child: Text(
          _language.label(
            'వేలు లేదా స్టైలస్‌తో లేత అక్షరం ఆకారాన్ని అనుసరించండి. '
                'గుర్తు పెట్టుకుని రాయడానికి అక్షరాన్ని దాచండి. పెన్సిల్‌కు తిరిగి రావడానికి రంగును ఎంచుకోండి.\n\n'
                'రబ్బరు ఒక గీత మొత్తాన్ని చెరుపుతుంది. వెనక్కి తీసుకోండి బటన్‌తో చెరిపిన గీతలను లేదా పేజీని తిరిగి పొందవచ్చు.\n\n'
                'ఇది అక్షరాల ఆకారాల సాధన మాత్రమే. గీతల క్రమాన్ని నేర్పే పాఠం లేదా చేతిరాతను గుర్తించే వ్యవస్థ కాదు. '
                'గీతల క్రమం చూపడానికి ప్రత్యేకంగా తయారు చేసి సమీక్షించిన పాఠ్య సమాచారం అవసరం.\n\n'
                'ముందుగా వర్గాన్ని, తరువాత చిన్న అక్షరాల సమూహాన్ని ఎంచుకోండి. గుణింతాలు హల్లుల వారీగా ఉన్నాయి. '
                'ముందు, తరువాత బటన్లు ఎంచుకున్న సమూహంలోనే ఉంటాయి. ం, ః గుర్తులను అతో చూపిస్తాం; అవి అదనపు అచ్చులు కావు. '
                'అరుదైన రూపాలకు గమనికలు ఉన్నాయి. రోమన్ లిపి సూచనలు చదవడానికి మాత్రమే; ఆడియో కాదు.\n\n'
                'యాప్ తెరిచి ఉన్నంతసేపే మీ రాత మెమరీలో ఉంటుంది. దాన్ని శాశ్వతంగా భద్రపరచము, '
                'అప్‌లోడ్ చేయము లేదా ఆటల పురోగతిలో కలపము.',
            'Use a finger or stylus to follow the pale printed letter. '
                'Hide the letter to practise from memory. Choose a colour to return '
                'to the pencil.\n\n'
                'The eraser removes a whole stroke. Undo also restores erased strokes '
                'or a cleared page.\n\n'
                'This is shape practice, not a stroke-order lesson or handwriting '
                'recognition. Stroke-order animation needs separately authored and '
                'reviewed teaching paths.\n\n'
                'Choose a category, then a small letter group. Guninthalu are '
                'organised by consonant. Previous and Next stay in the selected set. '
                'The marks ం and ః '
                'are shown with అ, separately from the vowels. Uncommon traditional '
                'forms are labelled. Roman labels are reading guides, not audio.\n\n'
                'Your drawings stay in memory while the app is open. They are never '
                'saved, uploaded or added to game progress.',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_language.label('అర్థమైంది', 'Got it')),
        ),
      ],
    ),
  );

  void _selectLetter(int index) {
    if (index == _selected) return;
    _session.cancel();
    setState(() => _selected = index);
  }

  void _pickLetter({bool allCategories = false, bool chooseSet = false}) {
    _session.cancel();
    final path = writingCollectionPath(_collection!.id);
    setState(() {
      _browserStart = allCategories
          ? null
          : chooseSet
          ? path.length > 1
                ? path[path.length - 2]
                : null
          : _collection;
      _choosing = true;
    });
  }

  Future<void> _compare() async {
    if (_comparisonOpen || !_session.hasInk || _session.isDrawing) return;
    final selected = _selected;
    final collection = _collection!;
    final session = _session;
    setState(() => _comparisonOpen = true);
    final action = await showModalBottomSheet<_ComparisonAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _language.label('మీ రాతను చూసుకోండి', 'Look at your writing'),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _ComparisonPage(
                      label: _language.label('అక్షరం', 'Reference'),
                      child: Center(
                        child: FittedBox(
                          child: Text(
                            collection.letters[selected].text,
                            style: const TextStyle(
                              fontFamily: PremiumTeluguText.fontFamily,
                              fontSize: 110,
                              height: 1.3,
                              color: AppColors.actionBlue,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ComparisonPage(
                      label: _language.label('మీ రాత', 'Your writing'),
                      child: CustomPaint(painter: WritingInkPainter(session)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _language.label(
                  'కలిసి చూసుకుందాం. ఈ సాధనకు స్కోరు లేదు.',
                  'Take a look together. This practice has no score.',
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              if (selected < collection.letters.length - 1)
                _WritingButton(
                  language: _language,
                  telugu: 'తరువాతి అక్షరం',
                  english: 'Next letter',
                  onPressed: () =>
                      Navigator.pop(context, _ComparisonAction.next),
                )
              else
                _WritingButton(
                  language: _language,
                  telugu: 'మరో సమూహం ఎంచుకోండి',
                  english: 'Choose another set',
                  onPressed: () =>
                      Navigator.pop(context, _ComparisonAction.anotherSet),
                ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 56),
                ),
                child: Text(_language.label('ఇంకా రాద్దాం', 'Keep practising')),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    setState(() {
      _comparisonOpen = false;
      if (action == _ComparisonAction.next) {
        _selected = selected + 1;
      }
    });
    if (action == _ComparisonAction.anotherSet) {
      _pickLetter(chooseSet: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_choosing) {
      return WritingBrowser(
        language: _language,
        onLanguageChanged: _changeLanguage,
        initialCollection: _browserStart,
        selectedId: _collection == null ? null : _letter.id,
        active: widget.active,
        onBack: widget.onBack,
        onSelected: (collection, index) => setState(() {
          _collection = collection;
          _selected = index;
          _choosing = false;
        }),
      );
    }
    return PopScope<Object?>(
      canPop: !widget.active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.active) _pickLetter();
      },
      child: _practice(context),
    );
  }

  Widget _practice(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final largeText =
        MediaQuery.textScalerOf(
          context,
        ).scale(theme.textTheme.bodyLarge?.fontSize ?? 16) >
        20;
    return Scaffold(
      backgroundColor: dark
          ? AppColors.darkBackground
          : const Color(0xFFFFFAF1),
      appBar: WritingHeader(
        title: _language.label('అక్షరాల రాత', 'Practice writing'),
        language: _language,
        onLanguageChanged: _changeLanguage,
        leading: BackButton(onPressed: _pickLetter),
        actions: [
          IconButton(
            key: const ValueKey('writing-all-categories'),
            tooltip: _language.label('అన్ని వర్గాలు', 'All writing categories'),
            onPressed: () => _pickLetter(allCategories: true),
            icon: const Icon(Icons.grid_view_rounded),
          ),
          IconButton(
            tooltip: _language.label(
              'రాత సాధన గురించి',
              'About writing practice',
            ),
            onPressed: _showHelp,
            icon: const Icon(Icons.help_outline_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, viewport) {
            final wide =
                !largeText &&
                viewport.maxWidth >= 760 &&
                viewport.maxHeight >= 480;
            if (wide) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _fittedPaper()),
                        const SizedBox(width: 32),
                        SizedBox(
                          width: 320,
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _letterSelector(),
                                const SizedBox(height: 16),
                                _instructions(),
                                const SizedBox(height: 16),
                                _referenceSwitch(),
                                const SizedBox(height: 12),
                                _footer(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            if (!largeText &&
                viewport.maxWidth >= 360 &&
                viewport.maxHeight >= 540) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _letterSelector(),
                        const SizedBox(height: 8),
                        _instructions(compact: widget.onBack != null),
                        const SizedBox(height: 8),
                        Expanded(child: _fittedPaper()),
                        _referenceSwitch(),
                        _footer(),
                      ],
                    ),
                  ),
                ),
              );
            }
            return SingleChildScrollView(
              key: const ValueKey('writing-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (largeText) ...[
                        Text(
                          _language.label('అక్షరాల రాత', 'Practice writing'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      _letterSelector(),
                      const SizedBox(height: 18),
                      _instructions(),
                      const SizedBox(height: 12),
                      Center(
                        child: SizedBox.square(
                          dimension: math.min(viewport.maxWidth - 32, 400),
                          child: _paper(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _referenceSwitch(),
                      _footer(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _letterSelector() => Row(
    children: [
      IconButton(
        key: const ValueKey('writing-previous'),
        tooltip: _language.label('ముందు అక్షరం', 'Previous letter'),
        onPressed: _selected > 0 ? () => _selectLetter(_selected - 1) : null,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: OutlinedButton(
          key: const ValueKey('writing-choose-letter'),
          onPressed: _pickLetter,
          style: OutlinedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.surface,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size(48, 64),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Column(
            children: [
              Text(
                '${_letter.text} · ${_letter.guide}',
                style: const TextStyle(
                  fontFamily: PremiumTeluguText.fontFamily,
                  fontSize: 24,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                _language.label('అక్షరాన్ని ఎంచుకోండి', 'Choose letter'),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 4),
      IconButton(
        key: const ValueKey('writing-next'),
        tooltip: _language.label('తరువాతి అక్షరం', 'Next letter'),
        onPressed: _selected < _collection!.letters.length - 1
            ? () => _selectLetter(_selected + 1)
            : null,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ],
  );

  Widget _instructions({bool compact = false}) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          _language.label(
            _showReference
                ? 'లేత అక్షరాన్ని వేలితో అనుసరించండి.'
                : 'గుర్తు పెట్టుకుని రాయండి. సహాయం కోసం అక్షరాన్ని చూపండి.',
            compact
                ? _showReference
                      ? 'Follow the pale letter.'
                      : 'Write from memory.'
                : _showReference
                ? 'Follow the pale letter with your finger.'
                : 'Write from memory. Show the letter for help.',
          ),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        if (_letter.note != null) ...[
          const SizedBox(height: 4),
          Text(
            _language.label(_letter.teluguNote!, _letter.note!),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _fittedPaper() => LayoutBuilder(
    builder: (context, constraints) => Center(
      child: SizedBox.square(
        dimension: math.min(
          520,
          math.min(constraints.maxWidth, constraints.maxHeight),
        ),
        child: _paper(),
      ),
    ),
  );

  Widget _paper() => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFB6CEEF), width: 2),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(alpha: 0.07),
          offset: const Offset(0, 5),
          blurRadius: 16,
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(2),
      child: WritingCanvas(
        key: const ValueKey('writing-canvas'),
        session: _session,
        letter: _letter.text,
        showReference: _showReference,
        enabled: widget.active,
        semanticsLabel: _language.label(
          '${_letter.text} రాయడానికి పేజీ. వేలు లేదా స్టైలస్ ఉపయోగించండి.',
          'Writing page for ${_letter.text}. Finger or stylus input.',
        ),
      ),
    ),
  );

  Widget _referenceSwitch() => SwitchListTile.adaptive(
    key: const ValueKey('writing-reference'),
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(_language.label('అక్షరం చూపు', 'Show letter')),
    value: _showReference,
    onChanged: (value) => setState(() => _showReference = value),
  );

  Widget _footer() {
    final theme = Theme.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: _session.updates,
      builder: (context, _, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 0,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final ink in _inks)
                    _inkButton(
                      _language.label(ink.telugu, ink.name),
                      ink.color,
                    ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: const ValueKey('writing-eraser'),
                    tooltip: _language.label(
                      'గీత చెరుపు / పెన్సిల్',
                      'Stroke eraser / Pencil',
                    ),
                    isSelected: _session.tool == WritingTool.eraser,
                    onPressed: _session.selectEraser,
                    style: IconButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      backgroundColor: _session.tool == WritingTool.eraser
                          ? theme.colorScheme.primaryContainer
                          : null,
                    ),
                    icon: const EraserIcon(size: 24),
                  ),
                  IconButton(
                    key: const ValueKey('writing-undo'),
                    tooltip: _language.label(
                      'వెనక్కి తీసుకోండి',
                      'Undo last action',
                    ),
                    onPressed: _session.canUndo ? _session.undo : null,
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  IconButton(
                    key: const ValueKey('writing-clear'),
                    tooltip: _language.label(
                      'పేజీ చెరుపు (తిరిగి పొందవచ్చు)',
                      'Clear page (can be undone)',
                    ),
                    onPressed: _session.hasInk ? _session.clear : null,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
            ],
          ),
          if (_session.notice != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _language.label(
                    'ఈ పేజీ నిండింది. సాధన కొనసాగించడానికి వెనక్కి తీసుకోండి లేదా పేజీని చెరపండి.',
                    _session.notice!,
                  ),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ),
          const SizedBox(height: 8),
          _WritingButton(
            language: _language,
            key: const ValueKey('writing-done'),
            telugu: 'నా రాత చూద్దాం',
            english: 'Look at my writing',
            onPressed: _session.hasInk && !_session.isDrawing ? _compare : null,
          ),
          const SizedBox(height: 10),
          Text(
            _language.label('స్కోరు లేదు · భద్రపరచము', 'Unscored · Not saved'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _inkButton(String name, Color color) {
    final selected =
        _session.tool == WritingTool.pencil && _session.color == color;
    return IconButton(
      tooltip: name,
      padding: const EdgeInsets.all(7),
      isSelected: selected,
      onPressed: () => _session.selectInk(color),
      icon: Container(
        width: 34,
        height: 34,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: selected
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
              : null,
        ),
      ),
    );
  }
}

class _WritingButton extends StatelessWidget {
  const _WritingButton({
    required this.telugu,
    required this.language,
    required this.english,
    required this.onPressed,
    super.key,
  });

  final String telugu;
  final WritingLanguage language;
  final String english;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.gold,
      foregroundColor: AppColors.ink,
      minimumSize: const Size(48, 60),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    child: Text(
      language.label(telugu, english),
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      textAlign: TextAlign.center,
    ),
  );
}

class _ComparisonPage extends StatelessWidget {
  const _ComparisonPage({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFB6CEEF)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: child,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}
