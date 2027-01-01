import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/activity_language_selector.dart';
import '../../shared/widgets/activity_selection.dart';
import 'culture_artwork.dart';
import 'culture_content.dart';

class CultureScreen extends StatefulWidget {
  const CultureScreen({this.onClose, super.key});

  /// Closes Culture when it is shown inside the app's tabs instead of a route.
  final VoidCallback? onClose;

  @override
  State<CultureScreen> createState() => _CultureScreenState();
}

class _CultureScreenState extends State<CultureScreen> {
  final _scroll = ScrollController();
  CultureTopic? _topic;
  int _index = 0;
  bool _telugu = false;

  String _label(String te, String en) => _telugu ? te : en;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _navigate(CultureTopic? topic, [int index = 0]) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _topic = topic;
      _index = index;
    });
  }

  void _back() {
    if (_topic != null) {
      _navigate(null);
    } else if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final topic = _topic;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    final showNameFirst = largeText && MediaQuery.sizeOf(context).height < 650;
    return PopScope<Object?>(
      canPop: topic == null && widget.onClose == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          backgroundColor: AppColors.actionBlue,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          leading: BackButton(onPressed: _back),
          title: largeText
              ? null
              : Text(
                  _label('మన సంస్కృతి', 'Telugu Culture'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
          actions: [
            ActivityLanguageSelector(
              isTelugu: _telugu,
              onChanged: (value) => setState(() => _telugu = value),
              keyPrefix: 'culture-language',
            ),
          ],
        ),
        body: ActivitySelectionBackground(
          gradient: dark
              ? null
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF2EAFB),
                    Color(0xFFFFF3E2),
                    Color(0xFFFFFCF5),
                  ],
                ),
          child: SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: SingleChildScrollView(
                  key: const ValueKey('culture-scroll'),
                  controller: _scroll,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (topic == null || !showNameFirst) ...[
                        Text(
                          topic?.telugu ?? 'మన సంస్కృతి',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        topic == null
                            ? Text(
                                _label(
                                  'మన కాలాన్ని తెలుగులో తెలుసుకుందాం',
                                  'A little Telugu, every day',
                                ),
                                style: theme.textTheme.titleMedium,
                              )
                            : _topicDescription(topic),
                        const SizedBox(height: 20),
                      ],
                      if (topic == null) ...[
                        _intro(largeText),
                        const SizedBox(height: 24),
                        for (final category in CultureTopic.values) ...[
                          _category(category, largeText),
                          const SizedBox(height: 14),
                        ],
                        Text(
                          _label(
                            'మీకు నచ్చిన వర్గాన్ని ఎంచుకుని మొదలుపెట్టండి.',
                            'Start anywhere. Explore at your own pace.',
                          ),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ] else ...[
                        _lesson(topic, largeText, showNameFirst: showNameFirst),
                        const SizedBox(height: 24),
                        Text(
                          _label('మరొకటి ఎంచుకోండి', 'Jump to a name'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _picker(topic, largeText),
                        const SizedBox(height: 24),
                        Text(
                          _note(topic),
                          key: const ValueKey('culture-note'),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: topic == null ? null : _navigation(topic),
      ),
    );
  }

  Widget _intro(bool largeText) {
    final text = Text(
      _label(
        'వారాల పేర్లు, తెలుగు నెలలు, ప్రకృతిలోని ఋతువులు. కలిసి నేర్చుకుందాం!',
        'Days we name. Months we follow. Seasons we discover together.',
      ),
      style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.5),
    );
    final artwork = SizedBox(
      width: largeText ? 100 : 126,
      child: const CultureArtwork(),
    );
    return largeText
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [artwork, text],
          )
        : Row(
            children: [
              Expanded(child: text),
              const SizedBox(width: 12),
              artwork,
            ],
          );
  }

  Widget _category(CultureTopic topic, bool largeText) {
    final theme = Theme.of(context);
    final (top, bottom) = switch (topic) {
      CultureTopic.weekdays => (
        const Color(0xFFFFF6D6),
        const Color(0xFFFFE6A3),
      ),
      CultureTopic.months => (const Color(0xFFF1E8FF), const Color(0xFFE0CEFF)),
      CultureTopic.seasons => (
        const Color(0xFFE4F8EF),
        const Color(0xFFBDEDDC),
      ),
    };
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          topic.telugu,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(topic.english, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          _label(topic.hintTe, topic.hintEn),
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
    final illustration = SizedBox(
      width: largeText ? 76 : 94,
      child: CultureArtwork(topic: topic),
    );
    return Semantics(
      button: true,
      child: ActivitySelectionCard(
        key: ValueKey('culture-topic-${topic.name}'),
        top: top,
        bottom: bottom,
        onTap: () => _navigate(topic),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: largeText
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    illustration,
                    const SizedBox(height: 8),
                    text,
                    const Icon(Icons.arrow_forward_rounded),
                  ],
                )
              : Row(
                  children: [
                    illustration,
                    const SizedBox(width: 16),
                    Expanded(child: text),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _topicDescription(CultureTopic topic) => Text(
    _label(topic.hintTe, topic.english),
    style: Theme.of(context).textTheme.titleMedium,
  );

  Widget _lesson(
    CultureTopic topic,
    bool largeText, {
    required bool showNameFirst,
  }) {
    final theme = Theme.of(context);
    final entry = topic.entries[_index];
    final season = topic == CultureTopic.months
        ? cultureSeasons[_index ~/ 2]
        : null;
    final contextWidgets = [
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
          _label(
            '${_index + 1} / ${topic.entries.length}',
            '${_index + 1} of ${topic.entries.length}',
          ),
          style: theme.textTheme.titleSmall,
        ),
      ),
      Center(
        child: SizedBox(
          height: largeText ? 88 : 116,
          child: CultureArtwork(topic: topic),
        ),
      ),
    ];
    return Material(
      color: theme.brightness == Brightness.dark
          ? theme.colorScheme.surface
          : Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: showNameFirst
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 16)
            : const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!showNameFirst) ...contextWidgets,
            if (!showNameFirst) const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                entry.telugu,
                key: const ValueKey('culture-current-name'),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              entry.reading,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (topic != CultureTopic.months) ...[
              const SizedBox(height: 6),
              Text(
                entry.meaning,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ],
            if (showNameFirst) ...[
              const SizedBox(height: 12),
              ...contextWidgets,
              Text(
                topic.telugu,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              _topicDescription(topic),
            ],
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Text(switch (topic) {
              CultureTopic.weekdays => _label(
                'తరువాతి రోజు: ${topic.entries[(_index + 1) % 7].telugu}',
                'Next comes ${topic.entries[(_index + 1) % 7].meaning}. Say both names together.',
              ),
              CultureTopic.months => _label(
                '${season!.telugu}లోని మాసం.',
                'Part of ${season.reading} (${season.meaning.toLowerCase()}).',
              ),
              CultureTopic.seasons => _label(
                '${cultureMonths[_index * 2].telugu}, ${cultureMonths[_index * 2 + 1].telugu} మాసాలు.',
                '${cultureMonths[_index * 2].meaning} and ${cultureMonths[_index * 2 + 1].meaning} belong to this season.',
              ),
            }, style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
          ],
        ),
      ),
    );
  }

  Widget _picker(CultureTopic topic, bool largeText) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = largeText || constraints.maxWidth < 300
          ? 1
          : constraints.maxWidth > 650
          ? 3
          : 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (var index = 0; index < topic.entries.length; index++)
            SizedBox(
              width: (constraints.maxWidth - (columns - 1) * 10) / columns,
              child: OutlinedButton(
                key: ValueKey('culture-entry-$index'),
                onPressed: () => _navigate(topic, index),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  backgroundColor: index == _index
                      ? AppColors.gold
                      : Theme.of(context).colorScheme.surface,
                  foregroundColor: index == _index
                      ? AppColors.ink
                      : Theme.of(context).colorScheme.onSurface,
                  side: BorderSide(
                    color: index == _index
                        ? AppColors.deepOrange
                        : Theme.of(context).colorScheme.outline,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Semantics(
                  selected: index == _index,
                  child: Text(
                    topic.entries[index].telugu,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  String _note(CultureTopic topic) => switch (topic) {
    CultureTopic.weekdays => _label(
      'శనివారం తరువాత మళ్లీ ఆదివారం వస్తుంది. వారానికి ఏడు రోజులు.',
      'After Saturday comes Sunday again. A week has seven days.',
    ),
    CultureTopic.months => _label(
      'ఇవి తెలుగు చాంద్రమాన మాసాల పేర్లు. ఆంగ్ల నెలల తేదీలతో స్థిరంగా సరిపోవు. కొన్ని సంవత్సరాల్లో అధిక మాసం వస్తుంది.',
      'These are Telugu lunar month names, not fixed Gregorian date ranges. Some years include an extra month, called Adhika masam.',
    ),
    CultureTopic.seasons => _label(
      'ఇక్కడ చాంద్రమాన పద్ధతిలో మాసాలను ఋతువులతో జత చేశాం. వాతావరణం ప్రాంతాన్ని బట్టి మారుతుంది.',
      'These pairings follow the traditional lunar-month grouping. Local weather and other calendar conventions can differ.',
    ),
  };

  Widget _navigation(CultureTopic topic) => Material(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = MediaQuery.textScalerOf(context).scale(16) > 22;
          final width = stacked
              ? constraints.maxWidth
              : (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              SizedBox(
                width: width,
                child: OutlinedButton.icon(
                  key: const ValueKey('culture-previous'),
                  onPressed: _index == 0
                      ? null
                      : () => _navigate(topic, _index - 1),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(_label('వెనుకకు', 'Previous')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                ),
              ),
              SizedBox(
                width: width,
                child: FilledButton(
                  key: const ValueKey('culture-next'),
                  onPressed: () {
                    if (_index == topic.entries.length - 1) {
                      _navigate(null);
                    } else {
                      _navigate(topic, _index + 1);
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 56),
                    backgroundColor: AppColors.actionBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    _index == topic.entries.length - 1
                        ? _label('వర్గాలు', 'Categories')
                        : _label('తరువాత', 'Next'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
