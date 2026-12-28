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
  int _base = 0;
  WritingCollection? _practiceSet;
  WritingCollection? _browserStart;
  bool _choosing = true;
  bool _showReference = true;
  bool _comparisonOpen = false;
  WritingLanguage _language = WritingLanguage.english;

  void _changeLanguage(WritingLanguage language) {
    if (_language == language) return;
    setState(() => _language = language);
  }

  WritingCollection? get _family =>
      _practiceSet?.children.isNotEmpty == true ? _practiceSet : null;
  WritingCollection get _collection =>
      _family?.children[_base] ?? _practiceSet!;
  WritingLetter get _letter => _collection.letters[_selected];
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
            'అక్షరం మీద వేలితో లేదా స్టైలస్‌తో రాయండి. '
                'గుర్తు పెట్టుకుని రాయడానికి అక్షరాన్ని దాచండి. పెన్సిల్‌కు తిరిగి రావడానికి రంగును ఎంచుకోండి.\n\n'
                'రబ్బరు ఒక గీత మొత్తాన్ని చెరుపుతుంది. వెనక్కి తీసుకోండి బటన్‌తో చెరిపిన గీతలను లేదా పేజీని తిరిగి పొందవచ్చు.\n\n'
                'ఇది అక్షరాల ఆకారాల సాధన మాత్రమే. గీతల క్రమాన్ని నేర్పే పాఠం లేదా చేతిరాతను గుర్తించే వ్యవస్థ కాదు. '
                'గీతల క్రమం చూపడానికి ప్రత్యేకంగా తయారు చేసి సమీక్షించిన పాఠ్య సమాచారం అవసరం.\n\n'
                'ముందుగా వర్గాన్ని, తరువాత చిన్న అక్షరాల సమూహాన్ని ఎంచుకోండి. మరిన్ని అక్షరాల కోసం వరుసను పక్కకు జరపండి. '
                'రాయాల్సిన అక్షరాన్ని తాకండి. గుణింతాల కోసం పై వరుసలో హల్లును ఎంచుకోండి. '
                'ముందు, తరువాత బటన్లు ఎంచుకున్న సమూహంలోనే ఉంటాయి; గుణింతాల్లో చివరి రూపం తరువాత తదుపరి హల్లుకు వెళ్తాయి. ం, ః గుర్తులను ‘అ’తో చూపిస్తాం; అవి అదనపు అచ్చులు కావు. '
                'అరుదైన రూపాలకు గమనికలు ఉన్నాయి. రోమన్ లిపి సూచనలు చదవడానికి మాత్రమే; ఆడియో కాదు.\n\n'
                'యాప్ తెరిచి ఉన్నంతసేపే మీ రాత మెమరీలో ఉంటుంది. దాన్ని శాశ్వతంగా భద్రపరచము, '
                'అప్‌లోడ్ చేయము లేదా ఆటల పురోగతిలో కలపము.',
            'Trace the letter with your finger or a stylus. '
                'Hide the letter to practise from memory. Choose a colour to return '
                'to the pencil.\n\n'
                'The eraser removes a whole stroke. Undo also restores erased strokes '
                'or a cleared page.\n\n'
                'This is shape practice, not a stroke-order lesson or handwriting '
                'recognition. Stroke-order animation needs separately authored and '
                'reviewed teaching paths.\n\n'
                'Choose a category, then a small letter group. Swipe the row '
                'sideways and tap a letter to practise it below. For Guninthalu, '
                'choose a consonant in the top row and a form in the next row. '
                'Previous and Next stay in the selected set. In Guninthalu, '
                'Next continues to the next consonant after the last form. '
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

  void _selectBase(int index) {
    if (index == _base) return;
    _session.cancel();
    setState(() {
      _base = index;
      _selected = 0;
    });
  }

  // In Guninthalu, Next and Previous carry over to the neighbouring consonant.
  bool get _hasNext =>
      _selected < _collection.letters.length - 1 ||
      (_family != null && _base < _family!.children.length - 1);

  bool get _hasPrevious => _selected > 0 || (_family != null && _base > 0);

  void _goNext() {
    if (_selected < _collection.letters.length - 1) {
      _selectLetter(_selected + 1);
    } else if (_hasNext) {
      _selectBase(_base + 1);
    }
  }

  void _goPrevious() {
    if (_selected > 0) {
      _selectLetter(_selected - 1);
    } else if (_hasPrevious) {
      _session.cancel();
      setState(() {
        _base--;
        _selected = _collection.letters.length - 1;
      });
    }
  }

  void _pickSet({bool allCategories = false}) {
    _session.cancel();
    final path = writingCollectionPath(_practiceSet!.id);
    setState(() {
      _browserStart = !allCategories && path.length > 1
          ? path[path.length - 2]
          : null;
      _choosing = true;
    });
  }

  Future<void> _compare() async {
    if (_comparisonOpen || !_session.hasInk || _session.isDrawing) return;
    final selected = _selected;
    final collection = _collection;
    final session = _session;
    final hasNext = _hasNext;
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
                      child: WritingReference(
                        letter: collection.letters[selected].text,
                        color: AppColors.actionBlue,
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
              if (hasNext)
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
                  telugu: _family == null
                      ? 'మరో సమూహం ఎంచుకోండి'
                      : 'మరో వర్గం ఎంచుకోండి',
                  english: _family == null
                      ? 'Choose another set'
                      : 'Choose another group',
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
    setState(() => _comparisonOpen = false);
    if (action == _ComparisonAction.next) {
      _goNext();
    } else if (action == _ComparisonAction.anotherSet) {
      _pickSet();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_choosing) {
      return WritingBrowser(
        language: _language,
        onLanguageChanged: _changeLanguage,
        initialCollection: _browserStart,
        active: widget.active,
        onBack: widget.onBack,
        onSelected: (collection) => setState(() {
          if (_practiceSet?.id != collection.id) {
            _base = 0;
            _selected = 0;
          }
          _practiceSet = collection;
          _choosing = false;
        }),
      );
    }
    return PopScope<Object?>(
      canPop: !widget.active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.active) _pickSet();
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
        leading: BackButton(onPressed: _pickSet),
        actions: [
          IconButton(
            key: const ValueKey('writing-all-categories'),
            tooltip: _language.label('అన్ని వర్గాలు', 'All writing categories'),
            onPressed: () => _pickSet(allCategories: true),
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
                    padding: EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: _family == null ? 24 : 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _letterSelector(),
                        const SizedBox(height: 12),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _fittedPaper()),
                              const SizedBox(width: 32),
                              SizedBox(
                                width: 320,
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _letterNavigation(),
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
                      ],
                    ),
                  ),
                ),
              );
            }
            if (!largeText &&
                viewport.maxWidth >= 360 &&
                viewport.maxHeight >= (_family == null ? 540 : 635)) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _letterSelector(),
                        _letterNavigation(compact: true),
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
                      _letterNavigation(),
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

  Widget _letterSelector() {
    final family = _family;
    final collection = _collection;
    final scaler = MediaQuery.textScalerOf(context);
    final forms = _LetterStrip(
      key: ValueKey(collection.id),
      letters: collection.letters,
      selected: _selected,
      tileWidth: math.max(64, scaler.scale(24) * 2.4 + 8),
      label: _language.label(
        'సాధన అక్షరాలు: ${collection.title}',
        'Practice letters: ${collection.english}',
      ),
      onSelected: _selectLetter,
    );
    if (family == null) return forms;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LetterStrip(
          compact: true,
          scrollKey: const ValueKey('writing-base-strip'),
          letters: [for (final base in family.children) base.letters.first],
          selected: _base,
          tileWidth: math.max(52, scaler.scale(20) * 2.4 + 8),
          label: _language.label(
            'హల్లును ఎంచుకోండి: ${family.title}',
            'Choose a consonant: ${family.english}',
          ),
          onSelected: _selectBase,
        ),
        Container(
          key: const ValueKey('writing-base-divider'),
          height: 1.5,
          margin: const EdgeInsets.only(top: 2, bottom: 6),
          decoration: BoxDecoration(
            color: dark
                ? Theme.of(context).colorScheme.outlineVariant
                : const Color(0xFFD9CFE8),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            _language.label(collection.title, collection.english),
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        forms,
      ],
    );
  }

  Widget _letterNavigation({bool compact = false}) => Row(
    children: [
      IconButton(
        key: const ValueKey('writing-previous'),
        tooltip: _language.label('ముందు అక్షరం', 'Previous letter'),
        onPressed: _hasPrevious ? _goPrevious : null,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      Expanded(child: _instructions(compact: compact)),
      IconButton(
        key: const ValueKey('writing-next'),
        tooltip: _language.label('తరువాతి అక్షరం', 'Next letter'),
        onPressed: _hasNext ? _goNext : null,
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
                ? 'అక్షరం మీద వేలితో రాయండి.'
                : 'గుర్తు పెట్టుకుని రాయండి. సహాయం కోసం అక్షరాన్ని చూపండి.',
            compact
                ? _showReference
                      ? 'Trace the letter.'
                      : 'Write from memory.'
                : _showReference
                ? 'Trace the letter with your finger.'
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

class _LetterStrip extends StatefulWidget {
  const _LetterStrip({
    required this.letters,
    required this.selected,
    required this.tileWidth,
    required this.label,
    required this.onSelected,
    this.scrollKey = const ValueKey('writing-letter-strip'),
    this.compact = false,
    super.key,
  });

  final List<WritingLetter> letters;
  final int selected;
  final double tileWidth;
  final String label;
  final ValueChanged<int> onSelected;
  final Key scrollKey;
  final bool compact;

  @override
  State<_LetterStrip> createState() => _LetterStripState();
}

class _LetterStripState extends State<_LetterStrip> {
  static const _gap = 8.0;
  static const _tileColors = [
    (fill: Color(0xFFFFDDB7), outline: Color(0xFFAF673A)),
    (fill: Color(0xFFE7D6FF), outline: Color(0xFF8961B1)),
    (fill: Color(0xFFD2F0DB), outline: Color(0xFF4B805F)),
    (fill: Color(0xFFFFE7A8), outline: Color(0xFF937023)),
    (fill: Color(0xFFFFD5E1), outline: Color(0xFFA65474)),
  ];
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void didUpdateWidget(_LetterStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected ||
        oldWidget.tileWidth != widget.tileWidth) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _revealSelected(animate: true),
      );
    }
  }

  // Centre the chosen tile so the forms that come next stay in view.
  void _revealSelected({bool animate = false}) {
    if (!mounted || !_scroll.hasClients) return;
    final position = _scroll.position;
    final start = widget.selected * (widget.tileWidth + _gap);
    final target =
        (start + widget.tileWidth / 2 - position.viewportDimension / 2).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
    if ((target - position.pixels).abs() < 0.5) return;
    if (animate && !MediaQuery.disableAnimationsOf(context)) {
      _scroll.animateTo(
        target.toDouble(),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(target.toDouble());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label,
      container: true,
      explicitChildNodes: true,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (_) {
          _revealSelected();
          return false;
        },
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          scrollbarOrientation: ScrollbarOrientation.bottom,
          radius: const Radius.circular(4),
          child: SingleChildScrollView(
            key: widget.scrollKey,
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: _gap),
            child: Row(
              spacing: _gap,
              children: [
                for (final (index, letter) in widget.letters.indexed)
                  _tile(context, index, letter),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, int index, WritingLetter letter) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selected = index == widget.selected;
    final palette = _tileColors[index % _tileColors.length];
    final blue = dark ? AppColors.lightBlue : AppColors.deepBlue;
    final background = selected
        ? blue
        : dark
        ? Color.lerp(palette.fill, AppColors.darkBackground, 0.72)!
        : palette.fill;
    final lightTile = dark == selected;
    final foreground = lightTile ? AppColors.navy : Colors.white;
    final outline = selected
        ? blue
        : dark
        ? Color.lerp(palette.fill, AppColors.darkBackground, 0.42)!
        : palette.outline;
    final glyph = Text(
      letter.text,
      maxLines: 1,
      style: TextStyle(
        fontFamily: PremiumTeluguText.fontFamily,
        fontSize: widget.compact ? 20 : 24,
        height: 1.4,
        fontWeight: FontWeight.w700,
        decoration: selected && widget.compact
            ? TextDecoration.underline
            : null,
      ),
    );
    return SizedBox(
      width: widget.tileWidth,
      child: MergeSemantics(
        key: ValueKey('writing-${widget.compact ? 'base-' : ''}${letter.id}'),
        child: Semantics(
          label: '${letter.text}, ${letter.guide}',
          selected: selected,
          inMutuallyExclusiveGroup: true,
          child: OutlinedButton(
            onPressed: () => widget.onSelected(index),
            style:
                OutlinedButton.styleFrom(
                  minimumSize: Size(48, widget.compact ? 48 : 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  backgroundColor: background,
                  foregroundColor: foreground,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ).copyWith(
                  side: WidgetStateProperty.resolveWith((states) {
                    final focused = states.contains(WidgetState.focused);
                    return BorderSide(
                      color: focused ? (selected ? foreground : blue) : outline,
                      width: focused ? 2 : 1,
                    );
                  }),
                ),
            child: ExcludeSemantics(
              child: widget.compact
                  ? glyph
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        glyph,
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (selected) ...[
                              Icon(
                                Icons.check_rounded,
                                size: 12,
                                color: foreground,
                              ),
                              const SizedBox(width: 3),
                            ],
                            Flexible(
                              child: Text(
                                letter.guide,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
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
