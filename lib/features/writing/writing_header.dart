import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../widgets/premium_telugu_text.dart';

enum WritingLanguage {
  telugu,
  english;

  String label(String telugu, String english) =>
      this == WritingLanguage.telugu ? telugu : english;
}

class WritingHeader extends StatelessWidget implements PreferredSizeWidget {
  const WritingHeader({
    required this.title,
    required this.language,
    required this.onLanguageChanged,
    this.leading,
    this.actions = const [],
    super.key,
  });

  final String title;
  final WritingLanguage language;
  final ValueChanged<WritingLanguage> onLanguageChanged;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    final useMenu =
        largeText ||
        (MediaQuery.sizeOf(context).width < 360 && actions.length > 1);
    return AppBar(
      backgroundColor: AppColors.actionBlue,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 64,
      leading: leading,
      titleSpacing: leading == null ? 16 : 0,
      title: largeText
          ? null
          : Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: PremiumTeluguText.fontFamily,
                fontSize: 18,
                height: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
      actions: [
        ...actions,
        Padding(
          padding: const EdgeInsets.only(left: 4, right: 8),
          child: useMenu
              ? PopupMenuButton<WritingLanguage>(
                  key: const ValueKey('writing-language-menu'),
                  tooltip: language.label('భాష మార్చండి', 'Change language'),
                  initialValue: language,
                  onSelected: onLanguageChanged,
                  icon: const Icon(Icons.translate_rounded),
                  itemBuilder: (context) => [
                    for (final option in WritingLanguage.values)
                      CheckedPopupMenuItem(
                        key: ValueKey('writing-language-${option.name}'),
                        value: option,
                        checked: option == language,
                        child: Text(option.label('తెలుగు', 'English')),
                      ),
                  ],
                )
              : SizedBox(
                  width: 104,
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        child: SizedBox(
                          height: 32,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.deepBlue,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final option in WritingLanguage.values)
                            Expanded(
                              child: Semantics(
                                selected: option == language,
                                child: TextButton(
                                  key: ValueKey(
                                    'writing-language-${option.name}',
                                  ),
                                  onPressed: () => onLanguageChanged(option),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 32),
                                    padding: EdgeInsets.zero,
                                    foregroundColor: option == language
                                        ? AppColors.ink
                                        : Colors.white,
                                    backgroundColor: option == language
                                        ? AppColors.gold
                                        : Colors.transparent,
                                    shape: const StadiumBorder(),
                                    tapTargetSize: MaterialTapTargetSize.padded,
                                  ),
                                  child: Text(
                                    option.label('తెలుగు', 'EN'),
                                    semanticsLabel: option.label(
                                      'తెలుగు',
                                      'English',
                                    ),
                                    style: const TextStyle(
                                      fontFamily: PremiumTeluguText.fontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
