import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_settings_controller.dart';
import 'premium_telugu_text.dart';

class KidsLearningText extends StatelessWidget {
  const KidsLearningText(
    this.telugu, {
    this.english,
    this.style,
    this.englishStyle,
    this.center = false,
    super.key,
  }) : _isControl = false;

  /// A button/navigation label. By default the English line is always shown
  /// (Home, Classic, Writing and Progress stay bilingual). Kids, Practice and
  /// Riddles pass [followsHelper] so their controls are Telugu-only while
  /// English Helper is off.
  const KidsLearningText.control(
    this.telugu, {
    required String this.english,
    this.style,
    this.englishStyle,
    this.center = false,
    bool followsHelper = false,
    super.key,
  }) : _isControl = !followsHelper;

  final String telugu;
  final String? english;
  final TextStyle? style;
  final TextStyle? englishStyle;
  final bool center;
  final bool _isControl;

  /// Tooltip / screen-reader text for Kids and Practice: `telugu / english`
  /// while English Helper is on, Telugu only while it is off.
  static String label(BuildContext context, String telugu, String english) =>
      context.select<AppSettingsController, bool>(
        (settings) => settings.englishHelper,
      )
      ? '$telugu / $english'
      : telugu;

  @override
  Widget build(BuildContext context) {
    final showEnglish =
        _isControl ||
        context.select<AppSettingsController, bool>(
          (settings) => settings.englishHelper,
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        PremiumTeluguText(
          telugu,
          style: style,
          textAlign: center ? TextAlign.center : TextAlign.start,
        ),
        if (showEnglish && english != null) ...[
          const SizedBox(height: 4),
          Text(
            english!,
            textAlign: center ? TextAlign.center : TextAlign.start,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(
                  color:
                      style?.color ??
                      DefaultTextStyle.of(context).style.color ??
                      Theme.of(context).colorScheme.onSurfaceVariant,
                )
                .merge(englishStyle),
          ),
        ],
      ],
    );
  }
}
