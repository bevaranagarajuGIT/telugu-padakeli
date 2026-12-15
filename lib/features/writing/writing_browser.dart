import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/activity_selection.dart';
import '../../shared/widgets/feature_card.dart';
import '../../widgets/premium_telugu_text.dart';
import 'writing_artwork.dart';
import 'writing_header.dart';
import 'writing_letters.dart';

class WritingBrowser extends StatefulWidget {
  const WritingBrowser({
    required this.onSelected,
    required this.language,
    required this.onLanguageChanged,
    this.onBack,
    this.initialCollection,
    this.selectedId,
    this.active = true,
    super.key,
  });

  final void Function(WritingCollection collection, int index) onSelected;
  final WritingLanguage language;
  final ValueChanged<WritingLanguage> onLanguageChanged;
  final VoidCallback? onBack;
  final WritingCollection? initialCollection;
  final String? selectedId;
  final bool active;

  @override
  State<WritingBrowser> createState() => _WritingBrowserState();
}

class _WritingBrowserState extends State<WritingBrowser> {
  final _scroll = ScrollController();
  late final _path = widget.initialCollection == null
      ? <WritingCollection>[]
      : writingCollectionPath(widget.initialCollection!.id);
  WritingCollection? get _current => _path.lastOrNull;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _navigate(VoidCallback update) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(update);
  }

  void _open(WritingCollection collection) => _navigate(() {
    _path.add(collection);
  });

  void _back() {
    if (_path.isEmpty) {
      widget.onBack?.call();
    } else {
      _navigate(() {
        _path.removeLast();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final largeText =
        scaler.scale(theme.textTheme.bodyLarge?.fontSize ?? 16) > 20;
    final current = _current;
    final language = widget.language;
    final collections = current?.children ?? writingCollections;
    final letters = current?.letters ?? const <WritingLetter>[];
    final compactLetters = letters.length > 8 && !largeText;
    final letterSize = compactLetters ? 32.0 : 36.0;
    final title = current?.title ?? 'అక్షరాల రాత';
    final english = current?.english ?? 'Practice writing';
    final instruction = current == null
        ? language.label(
            'మొదలుపెట్టడానికి ఒక వర్గాన్ని ఎంచుకోండి.',
            'Choose a category to start.',
          )
        : letters.isNotEmpty
        ? language.label(
            'రాయడానికి ఒక అక్షరాన్ని ఎంచుకోండి.',
            'Choose a letter to practise.',
          )
        : current.group == WritingLetterGroup.guninthalu
        ? _path.length == 1
              ? language.label(
                  'ఒక హల్లుల వర్గాన్ని ఎంచుకోండి.',
                  'Choose a consonant group.',
                )
              : language.label(
                  'గుణింతాలు రాయడానికి ఒక హల్లును ఎంచుకోండి.',
                  'Choose a consonant for its vowel forms.',
                )
        : language.label(
            'ఒక అక్షరాల సమూహాన్ని ఎంచుకోండి.',
            'Choose a small set of letters.',
          );

    return PopScope<Object?>(
      canPop: !widget.active || (_path.isEmpty && widget.onBack == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.active) _back();
      },
      child: Scaffold(
        appBar: WritingHeader(
          title: language.label(title, english),
          language: language,
          onLanguageChanged: widget.onLanguageChanged,
          leading: _path.isNotEmpty || widget.onBack != null
              ? BackButton(
                  onPressed: _back,
                  style: IconButton.styleFrom(foregroundColor: Colors.white),
                )
              : null,
          actions: [
            if (_path.isNotEmpty)
              IconButton(
                key: const ValueKey('writing-all-categories'),
                tooltip: language.label(
                  'అన్ని వర్గాలు',
                  'All writing categories',
                ),
                onPressed: () => _navigate(() {
                  _path.clear();
                }),
                icon: const Icon(Icons.grid_view_rounded),
              ),
          ],
        ),
        body: ActivitySelectionBackground(
          gradient: theme.brightness == Brightness.dark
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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns =
                        ((constraints.maxWidth - 12) /
                                (math.max(
                                      compactLetters ? 72 : 108,
                                      scaler.scale(letterSize) *
                                          (compactLetters ? 2.1 : 2.8),
                                    ) +
                                    12))
                            .floor()
                            .clamp(1, 6);
                    return CustomScrollView(
                      key: const ValueKey('writing-letter-picker'),
                      controller: _scroll,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (largeText) ...[
                                  Text(
                                    language.label(title, english),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                _BrowserHeading(
                                  instruction: instruction,
                                  current: current,
                                  largeText: largeText,
                                  language: language,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (letters.isEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                            sliver: SliverToBoxAdapter(
                              child: LayoutBuilder(
                                builder: (context, available) {
                                  final count = largeText
                                      ? 1
                                      : current != null &&
                                            available.maxWidth >= 720
                                      ? 3
                                      : available.maxWidth >= 320
                                      ? 2
                                      : 1;
                                  final width =
                                      (available.maxWidth - 12 * (count - 1)) /
                                      count;
                                  return Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      for (final (index, collection)
                                          in collections.indexed)
                                        SizedBox(
                                          width: width,
                                          child: _CollectionTile(
                                            collection: collection,
                                            primary: current == null,
                                            largeText: largeText,
                                            index: index,
                                            language: language,
                                            onTap: () => _open(collection),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    mainAxisExtent:
                                        scaler.scale(letterSize) * 1.4 +
                                        scaler.scale(14) * 1.4 +
                                        24,
                                  ),
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final letter = letters[index];
                                return _LetterTile(
                                  letter: letter,
                                  selected: letter.id == widget.selectedId,
                                  fontSize: letterSize,
                                  onTap: () =>
                                      widget.onSelected(current!, index),
                                );
                              }, childCount: letters.length),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _groupColor(WritingLetterGroup group) => switch (group) {
  WritingLetterGroup.vowels => AppColors.purple,
  WritingLetterGroup.consonants => const Color(0xFFC25500),
  WritingLetterGroup.guninthalu => AppColors.actionBlue,
  WritingLetterGroup.marks => const Color(0xFF007D65),
};

const _setColors = [
  (Color(0xFFFFF5E7), Color(0xFFFFDFB7)),
  (Color(0xFFF4EEFF), Color(0xFFDFCCF5)),
  (Color(0xFFF0F7E9), Color(0xFFD4E8C3)),
  (Color(0xFFFFF7D9), Color(0xFFF5E3AA)),
  (Color(0xFFFFF0F2), Color(0xFFF2D0DC)),
];

class _BrowserHeading extends StatelessWidget {
  const _BrowserHeading({
    required this.instruction,
    required this.current,
    required this.largeText,
    required this.language,
  });

  final String instruction;
  final WritingCollection? current;
  final bool largeText;
  final WritingLanguage language;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.deepBlue,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: current != null
          ? Text(
              instruction,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white),
            )
          : Row(
              children: [
                Expanded(
                  child: Text(
                    language.label('రాయడం మొదలుపెడదాం', instruction),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!largeText) ...[
                  const SizedBox(width: 8),
                  const SizedBox(
                    width: 96,
                    height: 72,
                    child: WritingArtwork(),
                  ),
                ],
              ],
            ),
    ),
  );
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({
    required this.collection,
    required this.primary,
    required this.largeText,
    required this.index,
    required this.language,
    required this.onTap,
  });

  final WritingCollection collection;
  final bool primary;
  final bool largeText;
  final int index;
  final WritingLanguage language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _groupColor(collection.group);
    final foreground = theme.brightness == Brightness.dark
        ? Colors.white
        : AppColors.ink;
    final consonantChoice =
        collection.group == WritingLetterGroup.guninthalu &&
        collection.letters.isNotEmpty;
    final title = Text(
      consonantChoice ? collection.letters.first.text : collection.title,
      style: TextStyle(
        fontFamily: PremiumTeluguText.fontFamily,
        fontSize: consonantChoice ? 30 : 20,
        height: 1.5,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
    );
    final sample = collection.group == WritingLetterGroup.guninthalu
        ? 'కా'
        : collection.allLetters.first.text;
    if (primary) {
      return FeatureCard(
        key: ValueKey('writing-collection-${collection.id}'),
        title: collection.title,
        subtitle: language.label('ఎంచుకోండి', collection.english),
        icon: Icons.draw_rounded,
        illustration: WritingArtwork(letter: sample, color: color),
        background: color,
        foreground: Colors.white,
        compact: !largeText,
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, AppColors.navy, 0.18)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        onTap: onTap,
      );
    }
    final palette = _setColors[index % _setColors.length];
    final preview = collection.children.isEmpty
        ? collection.letters
        : collection.children.map((child) => child.letters.first);
    return Semantics(
      button: true,
      label: language.label(
        collection.title,
        '${collection.title}, ${collection.english}',
      ),
      onTap: onTap,
      child: ExcludeSemantics(
        child: ActivitySelectionCard(
          key: ValueKey('writing-collection-${collection.id}'),
          top: palette.$1,
          bottom: palette.$2,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (largeText)
                    title
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(fit: BoxFit.scaleDown, child: title),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    language.label('ఎంచుకోండి', collection.english),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                      fontSize: 12,
                    ),
                  ),
                  if (!consonantChoice) ...[
                    const SizedBox(height: 2),
                    SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(18) * 1.4,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            preview
                                .take(6)
                                .map((letter) => letter.text)
                                .join('  '),
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontFamily: PremiumTeluguText.fontFamily,
                              fontSize: 18,
                              height: 1.4,
                              color: foreground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LetterTile extends StatelessWidget {
  const _LetterTile({
    required this.letter,
    required this.selected,
    required this.fontSize,
    required this.onTap,
  });

  final WritingLetter letter;
  final bool selected;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? Colors.white
        : Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: '${letter.text}, ${letter.guide}',
      onTap: onTap,
      child: ExcludeSemantics(
        child: ActivitySelectionCard(
          key: ValueKey('writing-${letter.id}'),
          top: selected ? AppColors.purple : const Color(0xFFFFF7E9),
          bottom: selected ? AppColors.purple : const Color(0xFFFFE2BC),
          selected: selected,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: double.infinity,
                  height:
                      MediaQuery.textScalerOf(context).scale(fontSize) * 1.4,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      letter.text,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: PremiumTeluguText.fontFamily,
                        fontSize: fontSize,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    letter.guide,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
