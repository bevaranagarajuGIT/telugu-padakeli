import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../widgets/premium_telugu_text.dart';

class ActivityLanguageSelector extends StatelessWidget {
  const ActivityLanguageSelector({
    required this.isTelugu,
    required this.onChanged,
    required this.keyPrefix,
    this.useMenu = false,
    super.key,
  });

  final bool isTelugu;
  final ValueChanged<bool> onChanged;
  final String keyPrefix;
  final bool useMenu;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 8),
      child: useMenu || largeText
          ? PopupMenuButton<bool>(
              key: ValueKey('$keyPrefix-menu'),
              tooltip: isTelugu ? 'భాష మార్చండి' : 'Change language',
              initialValue: isTelugu,
              onSelected: onChanged,
              icon: const Icon(Icons.translate_rounded),
              itemBuilder: (context) => [
                for (final telugu in [true, false])
                  CheckedPopupMenuItem(
                    key: ValueKey(
                      '$keyPrefix-${telugu ? 'telugu' : 'english'}',
                    ),
                    value: telugu,
                    checked: telugu == isTelugu,
                    child: Text(telugu ? 'తెలుగు' : 'English'),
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
                      for (final telugu in [true, false])
                        Expanded(
                          child: Semantics(
                            selected: telugu == isTelugu,
                            child: TextButton(
                              key: ValueKey(
                                '$keyPrefix-${telugu ? 'telugu' : 'english'}',
                              ),
                              onPressed: () => onChanged(telugu),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 32),
                                padding: EdgeInsets.zero,
                                foregroundColor: telugu == isTelugu
                                    ? AppColors.ink
                                    : Colors.white,
                                backgroundColor: telugu == isTelugu
                                    ? AppColors.gold
                                    : Colors.transparent,
                                shape: const StadiumBorder(),
                                tapTargetSize: MaterialTapTargetSize.padded,
                              ),
                              child: Text(
                                telugu ? 'తెలుగు' : 'EN',
                                semanticsLabel: telugu ? 'తెలుగు' : 'English',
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
    );
  }
}
