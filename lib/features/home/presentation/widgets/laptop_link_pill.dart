import 'package:flutter/material.dart';
import 'package:traydrop/features/home/domain/home_models.dart';
import 'package:traydrop/theme/app_theme.dart';

/// Displays the current laptop LAN link status as a compact pill.
class LaptopLinkPill extends StatelessWidget {
  const LaptopLinkPill({
    required this.status,
    super.key,
  });

  final LaptopLinkStatus status;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final AppSpacingTokens spacing = AppSpacingTokens.of(context);

    final (String label, Color dotColor) = switch (status) {
      LaptopLinkStatus.idle => (
          'Idle',
          isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk,
        ),
      LaptopLinkStatus.servingOnLan => (
          'Serving on LAN',
          AppColors.statusServing,
        ),
      LaptopLinkStatus.paused => (
          'Paused',
          AppColors.statusPaused,
        ),
    };

    final Color surfaceColor =
        isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color borderColor =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm + 2,
        vertical: spacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: spacing.xs + 2),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
