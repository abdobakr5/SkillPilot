import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/app_strings.dart';

/// Reusable SkillPilot brand lockup combining the gradient S-arrow logo mark
/// with the SkillPilot wordmark, optionally framed in an elevated pill badge.
class SkillPilotLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final double spacing;
  final bool showBadge;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;

  const SkillPilotLogo({
    super.key,
    this.iconSize = 22,
    this.fontSize = 15,
    this.spacing = 8,
    this.showBadge = true,
    this.padding,
    this.backgroundColor,
  });

  /// Compact pill lockup suitable for AppBars and drawers.
  const SkillPilotLogo.compact({
    super.key,
    this.iconSize = 20,
    this.fontSize = 15,
    this.spacing = 8,
    this.showBadge = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    this.backgroundColor = AppColors.surfaceCard,
  });

  /// Borderless horizontal lockup suitable for inline headers and onboarding.
  const SkillPilotLogo.inline({
    super.key,
    this.iconSize = 24,
    this.fontSize = 17,
    this.spacing = 8,
    this.showBadge = false,
    this.padding,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo_mark.png',
          width: iconSize,
          height: iconSize,
          fit: BoxFit.contain,
        ),
        SizedBox(width: spacing),
        Text(
          AppStrings.appName,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );

    if (!showBadge) {
      return content;
    }

    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: content,
    );
  }
}
