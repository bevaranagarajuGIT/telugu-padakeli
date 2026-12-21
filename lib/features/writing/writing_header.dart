import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/activity_language_selector.dart';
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
        ActivityLanguageSelector(
          isTelugu: language == WritingLanguage.telugu,
          onChanged: (telugu) => onLanguageChanged(
            telugu ? WritingLanguage.telugu : WritingLanguage.english,
          ),
          keyPrefix: 'writing-language',
          useMenu: useMenu,
        ),
      ],
    );
  }
}
