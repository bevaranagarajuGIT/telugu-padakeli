import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class ActivitySelectionBackground extends StatelessWidget {
  const ActivitySelectionBackground({
    required this.child,
    this.gradient,
    super.key,
  });

  final Widget child;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient:
          gradient ??
          LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: Theme.of(context).brightness == Brightness.dark
                ? [AppColors.deepBlue, AppColors.darkBackground]
                : [
                    AppColors.deepBlue,
                    const Color(0xFF91DFFF),
                    AppColors.lightBlue,
                  ],
          ),
    ),
    child: child,
  );
}

class ActivitySelectionCard extends StatelessWidget {
  const ActivitySelectionCard({
    required this.top,
    required this.bottom,
    required this.onTap,
    required this.child,
    this.selected = false,
    super.key,
  });

  final Color top;
  final Color bottom;
  final VoidCallback? onTap;
  final Widget child;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Colors.white : AppColors.ink;
    final surfaceTop = dark
        ? Color.lerp(top, AppColors.darkBackground, 0.72)!
        : top;
    final surfaceBottom = dark
        ? Color.lerp(bottom, AppColors.darkBackground, 0.72)!
        : bottom;
    final radius = BorderRadius.circular(22);
    return Material(
      color: surfaceBottom,
      elevation: 5,
      shadowColor: AppColors.deepBlue.withValues(alpha: 0.3),
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [surfaceTop, surfaceBottom],
          ),
          borderRadius: radius,
          border: Border.all(
            color: selected
                ? dark
                      ? AppColors.gold
                      : AppColors.deepBlue
                : Colors.white.withValues(alpha: dark ? 0.3 : 0.8),
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          canRequestFocus: onTap != null,
          borderRadius: radius,
          focusColor: ink.withValues(alpha: 0.18),
          hoverColor: ink.withValues(alpha: 0.08),
          child: child,
        ),
      ),
    );
  }
}
